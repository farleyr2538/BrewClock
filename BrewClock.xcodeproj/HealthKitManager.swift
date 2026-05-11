import Foundation
import HealthKit

@Observable
final class HealthKitManager {
    private let healthStore = HKHealthStore()
    
    var isAuthorized = false
    var authorizationError: Error?
    
    // Request authorization to read sleep data
    func requestAuthorization() async throws {
        guard HKHealthStore.isHealthDataAvailable() else {
            throw HealthKitError.notAvailable
        }
        
        // Types we want to read
        let sleepType = HKObjectType.categoryType(forIdentifier: .sleepAnalysis)!
        let sleepScheduleType = HKObjectType.categoryType(forIdentifier: .sleepSchedule)!
        let typesToRead: Set<HKObjectType> = [sleepType, sleepScheduleType]
        
        do {
            try await healthStore.requestAuthorization(toShare: [], read: typesToRead)
            isAuthorized = true
        } catch {
            authorizationError = error
            throw error
        }
    }
    
    // Fetch the most recent wake-up time
    func fetchWakeUpTime() async throws -> WakeUpTime? {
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
    
    // Fetch bedtime from sleep schedule (user's target bedtime)
    func fetchSleepScheduleBedtime() async throws -> WakeUpTime? {
        guard HKHealthStore.isHealthDataAvailable() else {
            throw HealthKitError.notAvailable
        }
        
        guard let sleepScheduleType = HKObjectType.categoryType(forIdentifier: .sleepSchedule) else {
            return nil
        }
        
        // Look for sleep schedule in the past week
        let endDate = Date()
        let startDate = Calendar.current.date(byAdding: .day, value: -7, to: endDate)!
        
        let predicate = HKQuery.predicateForSamples(withStart: startDate, end: endDate)
        let sortDescriptor = NSSortDescriptor(key: HKSampleSortIdentifierStartDate, ascending: false)
        
        return try await withCheckedThrowingContinuation { continuation in
            let query = HKSampleQuery(
                sampleType: sleepScheduleType,
                predicate: predicate,
                limit: 1,  // Just get the most recent schedule
                sortDescriptors: [sortDescriptor]
            ) { _, samples, error in
                if let error = error {
                    continuation.resume(throwing: error)
                    return
                }
                
                guard let samples = samples as? [HKCategorySample],
                      let schedule = samples.first else {
                    continuation.resume(returning: nil)
                    return
                }
                
                // The sleep schedule's start date is the bedtime
                let bedtime = schedule.startDate
                let calendar = Calendar.current
                let components = calendar.dateComponents([.hour, .minute], from: bedtime)
                
                if let hour = components.hour, let minute = components.minute {
                    continuation.resume(returning: WakeUpTime(
                        hour: hour,
                        minute: minute,
                        date: bedtime
                    ))
                    return
                }
                
                continuation.resume(returning: nil)
            }
            
            healthStore.execute(query)
        }
    }
    
    // Fetch bedtime from actual sleep data (fallback if no schedule set)
    func fetchActualBedtime() async throws -> WakeUpTime? {
        guard HKHealthStore.isHealthDataAvailable() else {
            throw HealthKitError.notAvailable
        }
        
        let sleepType = HKCategoryType(.sleepAnalysis)
        
        // Look for sleep data from the past 48 hours
        let endDate = Date()
        let startDate = Calendar.current.date(byAdding: .hour, value: -48, to: endDate)!
        
        let predicate = HKQuery.predicateForSamples(withStart: startDate, end: endDate)
        let sortDescriptor = NSSortDescriptor(key: HKSampleSortIdentifierStartDate, ascending: false)
        
        return try await withCheckedThrowingContinuation { continuation in
            let query = HKSampleQuery(
                sampleType: sleepType,
                predicate: predicate,
                limit: 20,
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
                
                // Get the most recent sleep session's start time (bedtime)
                if let mostRecentSleep = sleepSamples.first {
                    let bedtime = mostRecentSleep.startDate
                    let calendar = Calendar.current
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
