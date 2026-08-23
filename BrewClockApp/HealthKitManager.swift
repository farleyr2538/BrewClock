import Foundation
import HealthKit

@Observable
final class HealthKitManager: @unchecked Sendable {
    private let healthStore = HKHealthStore()
    
    var isAuthorized = false
    var authorizationError: Error?
    var isBackgroundDeliveryEnabled = false
    
    private var observerQuery: HKObserverQuery?
    
    // Callback for when sleep data updates in the background
    var onSleepDataUpdated: (() async -> Void)?
    
    // Request authorization to read sleep data
    func requestAuthorization() async throws {
        guard HKHealthStore.isHealthDataAvailable() else {
            throw HealthKitError.notAvailable
        }
        
        // Types we want to read
        let sleepType = HKObjectType.categoryType(forIdentifier: .sleepAnalysis)!
        let typesToRead: Set<HKObjectType> = [sleepType]
        
        do {
            try await healthStore.requestAuthorization(toShare: [], read: typesToRead)
            await MainActor.run { isAuthorized = true }
        } catch {
            let err = error
            await MainActor.run { authorizationError = err }
            throw err
        }
    }
    
    // MARK: - Background Delivery
    
    /// Enable background delivery for sleep data
    /// This allows the app to be woken when new sleep data is written to HealthKit
    func enableBackgroundDelivery() async throws {
        guard HKHealthStore.isHealthDataAvailable() else {
            throw HealthKitError.notAvailable
        }
        
        guard isAuthorized else {
            throw HealthKitError.notAuthorized
        }
        
        let sleepType = HKObjectType.categoryType(forIdentifier: .sleepAnalysis)!
        
        // Enable background delivery with immediate frequency
        try await healthStore.enableBackgroundDelivery(
            for: sleepType,
            frequency: .immediate
        )
        
        // Set up observer query to listen for changes
        setupObserverQuery()
        
        await MainActor.run {
            isBackgroundDeliveryEnabled = true
        }
        
        print("✅ HealthKit background delivery enabled")
    }
    
    /// Disable background delivery for sleep data
    func disableBackgroundDelivery() async throws {
        guard HKHealthStore.isHealthDataAvailable() else {
            throw HealthKitError.notAvailable
        }
        
        let sleepType = HKObjectType.categoryType(forIdentifier: .sleepAnalysis)!
        
        try await healthStore.disableBackgroundDelivery(for: sleepType)
        
        // Stop observer query
        if let query = observerQuery {
            healthStore.stop(query)
            observerQuery = nil
        }
        
        await MainActor.run {
            isBackgroundDeliveryEnabled = false
        }
        
        print("🛑 HealthKit background delivery disabled")
    }
    
    /// Set up observer query to listen for sleep data changes
    private func setupObserverQuery() {
        // Enabling background delivery is idempotent, but executing a second
        // observer query would deliver duplicate updates — keep just one.
        guard observerQuery == nil else { return }

        let sleepType = HKObjectType.categoryType(forIdentifier: .sleepAnalysis)!
        
        // Create observer query that fires when sleep data changes
        let query = HKObserverQuery(sampleType: sleepType, predicate: nil) { [weak self] query, completionHandler, error in
            guard let self = self else {
                completionHandler()
                return
            }
            
            if let error = error {
                print("❌ Observer query error: \(error.localizedDescription)")
                completionHandler()
                return
            }
            
            print("🔔 Sleep data updated! Triggering background update...")
            
            // Trigger the callback on background update
            Task {
                await self.onSleepDataUpdated?()
                
                // IMPORTANT: Must call completion handler to tell iOS we're done
                completionHandler()
            }
        }
        
        observerQuery = query
        healthStore.execute(query)
        
        print("👂 Observer query set up for sleep data")
    }
    
    /// Restart observer query if needed (e.g., after app relaunch)
    func restartObserverQueryIfNeeded() {
        guard isBackgroundDeliveryEnabled else { return }
        guard observerQuery == nil else { return }
        
        setupObserverQuery()
        print("🔄 Observer query restarted")
    }
    
    // Fetch the most recent wake-up time (from schedule if available, otherwise actual)
    func fetchWakeUpTime() async throws -> WakeUpTime? {
        // Try to get scheduled wake time first
        if let scheduledWakeTime = try? await fetchScheduledWakeTime() {
            return scheduledWakeTime
        }
        
        // Fall back to actual wake time from sleep data
        return try await fetchActualWakeTime()
    }
    
    // Fetch scheduled wake time from sleep schedule
    private func fetchScheduledWakeTime() async throws -> WakeUpTime? {
        guard HKHealthStore.isHealthDataAvailable() else {
            throw HealthKitError.notAvailable
        }
        
        // Sleep schedule is stored as sleep analysis with categoryValue = sleepSchedule
        let sleepType = HKCategoryType(.sleepAnalysis)
        
        // Look for today's sleep schedule
        let calendar = Calendar.current
        let now = Date()
        let startOfToday = calendar.startOfDay(for: now)
        let endOfToday = calendar.date(byAdding: .day, value: 1, to: startOfToday)!
        
        // Also check yesterday in case the schedule spans across midnight
        let startOfYesterday = calendar.date(byAdding: .day, value: -1, to: startOfToday)!
        
        let predicate = HKQuery.predicateForSamples(withStart: startOfYesterday, end: endOfToday)
        let sortDescriptor = NSSortDescriptor(key: HKSampleSortIdentifierStartDate, ascending: false)
        
        return try await withCheckedThrowingContinuation { continuation in
            let query = HKSampleQuery(
                sampleType: sleepType,
                predicate: predicate,
                limit: 50, // Get multiple samples to find the schedule
                sortDescriptors: [sortDescriptor]
            ) { _, samples, error in
                if let error = error {
                    continuation.resume(throwing: error)
                    return
                }
                
                guard let samples = samples as? [HKCategorySample] else {
                    continuation.resume(returning: nil)
                    return
                }
                
                // Filter for sleep schedule samples (not actual sleep)
                // Sleep schedules have the value .asleepUnspecified or a specific schedule value
                // and their metadata often contains schedule-related info
                let scheduleSamples = samples.filter { sample in
                    // Check if this is a schedule by looking at metadata
                    if let metadata = sample.metadata,
                       let _ = metadata[HKMetadataKeyAppleDeviceCalibrated] {
                        return false // This is actual sleep data, not a schedule
                    }
                    
                    // Sleep schedules typically span future times and have long durations
                    let duration = sample.endDate.timeIntervalSince(sample.startDate)
                    let isReasonableSleepDuration = duration >= 4 * 3600 && duration <= 12 * 3600 // 4-12 hours
                    
                    // Check if it's flagged as a schedule
                    if #available(iOS 16.0, *) {
                        return sample.value == HKCategoryValueSleepAnalysis.asleepUnspecified.rawValue && isReasonableSleepDuration
                    } else {
                        return isReasonableSleepDuration
                    }
                }
                
                // Find the schedule that applies to today
                for schedule in scheduleSamples {
                    // The schedule's end date is the wake time
                    let wakeTime = schedule.endDate
                    let components = calendar.dateComponents([.hour, .minute], from: wakeTime)
                    
                    if let hour = components.hour, let minute = components.minute {
                        continuation.resume(returning: WakeUpTime(
                            hour: hour,
                            minute: minute,
                            date: wakeTime
                        ))
                        return
                    }
                }
                
                continuation.resume(returning: nil)
            }
            
            healthStore.execute(query)
        }
    }
    
    // Fetch actual wake time from sleep analysis
    private func fetchActualWakeTime() async throws -> WakeUpTime? {
        guard HKHealthStore.isHealthDataAvailable() else {
            throw HealthKitError.notAvailable
        }
        
        let sleepType = HKCategoryType(.sleepAnalysis)
        
        // Look for sleep data from the past 48 hours to catch recent wake times
        let endDate = Date()
        let startDate = Calendar.current.date(byAdding: .hour, value: -48, to: endDate)!
        
        let predicate = HKQuery.predicateForSamples(withStart: startDate, end: endDate)
        
        // Sort by end date (wake time) descending to get the most recent
        let sortDescriptor = NSSortDescriptor(key: HKSampleSortIdentifierEndDate, ascending: false)
        
        return try await withCheckedThrowingContinuation { continuation in
            let query = HKSampleQuery(
                sampleType: sleepType,
                predicate: predicate,
                limit: 20, // Get recent samples to find the latest wake
                sortDescriptors: [sortDescriptor]
            ) { _, samples, error in
                if let error = error {
                    continuation.resume(throwing: error)
                    return
                }
                
                guard let samples = samples as? [HKCategorySample] else {
                    continuation.resume(returning: nil)
                    return
                }
                
                // Filter for actual sleep periods (inBed, asleep, or awake)
                // and find the most recent wake-up time
                let sleepSamples = samples.filter { sample in
                    if #available(iOS 16.0, *) {
                        return sample.value == HKCategoryValueSleepAnalysis.asleepCore.rawValue ||
                               sample.value == HKCategoryValueSleepAnalysis.asleepDeep.rawValue ||
                               sample.value == HKCategoryValueSleepAnalysis.asleepREM.rawValue ||
                               sample.value == HKCategoryValueSleepAnalysis.asleepUnspecified.rawValue ||
                               sample.value == HKCategoryValueSleepAnalysis.inBed.rawValue
                    } else {
                        return sample.value == HKCategoryValueSleepAnalysis.asleep.rawValue ||
                               sample.value == HKCategoryValueSleepAnalysis.inBed.rawValue
                    }
                }
                
                // Get the most recent sleep session's end time (wake time)
                if let mostRecentSleep = sleepSamples.first {
                    let wakeTime = mostRecentSleep.endDate
                    let calendar = Calendar.current
                    let components = calendar.dateComponents([.hour, .minute], from: wakeTime)
                    
                    if let hour = components.hour, let minute = components.minute {
                        continuation.resume(returning: WakeUpTime(
                            hour: hour,
                            minute: minute,
                            date: wakeTime
                        ))
                        return
                    }
                }
                
                continuation.resume(returning: nil)
            }
            
            healthStore.execute(query)
        }
    }
    
    // Fetch scheduled bedtime from sleep schedule
    func fetchBedtime() async throws -> WakeUpTime? {
        guard HKHealthStore.isHealthDataAvailable() else {
            throw HealthKitError.notAvailable
        }
        
        // Try to get scheduled bedtime first
        if let scheduledBedtime = try? await fetchScheduledBedtime() {
            return scheduledBedtime
        }
        
        // Fall back to actual sleep data for bedtime
        return try await fetchActualBedtime()
    }
    
    // Fetch scheduled bedtime from sleep schedule
    private func fetchScheduledBedtime() async throws -> WakeUpTime? {
        guard HKHealthStore.isHealthDataAvailable() else {
            throw HealthKitError.notAvailable
        }
        
        let sleepType = HKCategoryType(.sleepAnalysis)
        
        // Look for today's sleep schedule (which may have started yesterday)
        let calendar = Calendar.current
        let now = Date()
        let startOfToday = calendar.startOfDay(for: now)
        let endOfToday = calendar.date(byAdding: .day, value: 1, to: startOfToday)!
        
        // Check from yesterday to cover schedules that start the night before
        let startOfYesterday = calendar.date(byAdding: .day, value: -1, to: startOfToday)!
        
        let predicate = HKQuery.predicateForSamples(withStart: startOfYesterday, end: endOfToday)
        let sortDescriptor = NSSortDescriptor(key: HKSampleSortIdentifierStartDate, ascending: false)
        
        return try await withCheckedThrowingContinuation { continuation in
            let query = HKSampleQuery(
                sampleType: sleepType,
                predicate: predicate,
                limit: 50,
                sortDescriptors: [sortDescriptor]
            ) { _, samples, error in
                if let error = error {
                    continuation.resume(throwing: error)
                    return
                }
                
                guard let samples = samples as? [HKCategorySample] else {
                    continuation.resume(returning: nil)
                    return
                }
                
                // Filter for sleep schedule samples
                let scheduleSamples = samples.filter { sample in
                    let duration = sample.endDate.timeIntervalSince(sample.startDate)
                    let durationHours = duration / 3600
                    
                    // Sleep schedules typically:
                    // 1. Have duration matching sleep goal (6-10 hours)
                    // 2. Have round times (00 or 30 minutes)
                    // 3. Don't have device calibration metadata (that's actual sleep)
                    let isGoodDuration = durationHours >= 6 && durationHours <= 10
                    
                    // Check for clean times
                    let calendar = Calendar.current
                    let startMin = calendar.component(.minute, from: sample.startDate)
                    let endMin = calendar.component(.minute, from: sample.endDate)
                    let hasCleanTimes = (startMin == 0 || startMin == 30) && (endMin == 0 || endMin == 30)
                    
                    // Check metadata - schedules typically don't have device calibration
                    let hasDeviceMetadata = sample.metadata?.keys.contains(HKMetadataKeyAppleDeviceCalibrated) ?? false
                    let isNotDeviceData = !hasDeviceMetadata
                    
                    if #available(iOS 16.0, *) {
                        let isScheduleValue = sample.value == HKCategoryValueSleepAnalysis.asleepUnspecified.rawValue
                        return (isScheduleValue || hasCleanTimes) && isGoodDuration && isNotDeviceData
                    } else {
                        return hasCleanTimes && isGoodDuration && isNotDeviceData
                    }
                }
                
                // Find the schedule that applies to today/tonight
                for schedule in scheduleSamples {
                    // The schedule's start date is the bedtime
                    let bedtime = schedule.startDate
                    let components = calendar.dateComponents([.hour, .minute], from: bedtime)
                    
                    if let hour = components.hour, let minute = components.minute {
                        continuation.resume(returning: WakeUpTime(
                            hour: hour,
                            minute: minute,
                            date: bedtime
                        ))
                        return
                    }
                }
                
                continuation.resume(returning: nil)
            }
            
            healthStore.execute(query)
        }
    }
    
    // Fetch actual bedtime from sleep analysis (fallback)
    private func fetchActualBedtime() async throws -> WakeUpTime? {
        guard HKHealthStore.isHealthDataAvailable() else {
            throw HealthKitError.notAvailable
        }
        
        let sleepType = HKCategoryType(.sleepAnalysis)
        
        // Look for sleep data from the past 48 hours
        let endDate = Date()
        let startDate = Calendar.current.date(byAdding: .hour, value: -48, to: endDate)!
        
        let predicate = HKQuery.predicateForSamples(withStart: startDate, end: endDate)
        // Sort by START date ascending to process samples chronologically
        let sortDescriptor = NSSortDescriptor(key: HKSampleSortIdentifierStartDate, ascending: true)
        
        return try await withCheckedThrowingContinuation { continuation in
            let query = HKSampleQuery(
                sampleType: sleepType,
                predicate: predicate,
                limit: 100, // Get enough samples to cover multiple sessions
                sortDescriptors: [sortDescriptor]
            ) { _, samples, error in
                if let error = error {
                    continuation.resume(throwing: error)
                    return
                }
                
                guard let samples = samples as? [HKCategorySample] else {
                    continuation.resume(returning: nil)
                    return
                }
                
                // Filter for actual sleep periods
                let sleepSamples = samples.filter { sample in
                    if #available(iOS 16.0, *) {
                        return sample.value == HKCategoryValueSleepAnalysis.asleepCore.rawValue ||
                               sample.value == HKCategoryValueSleepAnalysis.asleepDeep.rawValue ||
                               sample.value == HKCategoryValueSleepAnalysis.asleepREM.rawValue ||
                               sample.value == HKCategoryValueSleepAnalysis.asleepUnspecified.rawValue ||
                               sample.value == HKCategoryValueSleepAnalysis.inBed.rawValue
                    } else {
                        return sample.value == HKCategoryValueSleepAnalysis.asleep.rawValue ||
                               sample.value == HKCategoryValueSleepAnalysis.inBed.rawValue
                    }
                }
                
                guard !sleepSamples.isEmpty else {
                    continuation.resume(returning: nil)
                    return
                }
                
                // Group samples into continuous sleep sessions
                // A new session starts if there's a gap of more than 2 hours between samples
                var sessions: [[HKCategorySample]] = []
                var currentSession: [HKCategorySample] = []
                let maxGap: TimeInterval = 2 * 3600 // 2 hours
                
                for sample in sleepSamples {
                    if let lastSample = currentSession.last {
                        // Check if there's a significant gap between the end of the last sample
                        // and the start of this sample
                        let gap = sample.startDate.timeIntervalSince(lastSample.endDate)
                        if gap > maxGap {
                            // Start a new session
                            if !currentSession.isEmpty {
                                sessions.append(currentSession)
                            }
                            currentSession = [sample]
                        } else {
                            // Continue current session
                            currentSession.append(sample)
                        }
                    } else {
                        // First sample
                        currentSession = [sample]
                    }
                }
                
                // Don't forget the last session
                if !currentSession.isEmpty {
                    sessions.append(currentSession)
                }
                
                // Get the most recent session (the last one in our chronological list)
                guard let mostRecentSession = sessions.last else {
                    continuation.resume(returning: nil)
                    return
                }
                
                // Get the earliest start time from this session (this is the bedtime)
                if let earliestStart = mostRecentSession.map({ $0.startDate }).min() {
                    let calendar = Calendar.current
                    let components = calendar.dateComponents([.hour, .minute], from: earliestStart)
                    
                    if let hour = components.hour, let minute = components.minute {
                        continuation.resume(returning: WakeUpTime(
                            hour: hour,
                            minute: minute,
                            date: earliestStart
                        ))
                        return
                    }
                }
                
                continuation.resume(returning: nil)
            }
            
            healthStore.execute(query)
        }
    }
}

// MARK: - Supporting Types

struct WakeUpTime {
    let hour: Int
    let minute: Int
    let date: Date
}

enum HealthKitError: LocalizedError {
    case notAvailable
    case notAuthorized
    
    var errorDescription: String? {
        switch self {
        case .notAvailable:
            return "HealthKit is not available on this device"
        case .notAuthorized:
            return "HealthKit access not authorized"
        }
    }
}
