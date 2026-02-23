import React, { useState, useEffect, useCallback, useMemo, useRef } from 'react';
import {
  View,
  Text,
  StyleSheet,
  Pressable,
  useWindowDimensions,
  StatusBar,
  Modal,
  ScrollView,
  Animated,
  TextInput,
  KeyboardAvoidingView,
  Platform as RNPlatform,
} from 'react-native';
import { useSafeAreaInsets } from 'react-native-safe-area-context';
import { useRouter } from 'expo-router';
import { Settings, Coffee, Moon, AlertTriangle, Minus, Plus, X, Info } from 'lucide-react-native';
import * as Haptics from 'expo-haptics';
import { Platform } from 'react-native';
import CaffeineGraph, { getCaffeineLevel, getHoursToThreshold } from '@/components/CaffeineGraph';
import WakeTimePrompt from '@/components/WakeTimePrompt';
import { useWakeTime } from '@/hooks/useWakeTime';
import Colors from '@/constants/colors';

function formatTime(date: Date): string {
  const hours = date.getHours();
  const minutes = date.getMinutes();
  const ampm = hours >= 12 ? 'PM' : 'AM';
  const displayHours = hours % 12 || 12;
  const displayMinutes = minutes.toString().padStart(2, '0');
  return `${displayHours}:${displayMinutes} ${ampm}`;
}

type PopupType = 'caffeineMg' | 'cutoffHours' | null;

export default function CaffeineScreen() {
  const insets = useSafeAreaInsets();
  const router = useRouter();
  const { width } = useWindowDimensions();
  const { wakeHour, wakeMinute, bedtimeHour, bedtimeMinute, bedtimeDate, caffeineClearanceHours, caffeineMg, setCaffeineClearanceHours, setCaffeineMg, needsDailyWakeTime, confirmDailyWakeTime, isLoading } = useWakeTime();

  const [activePopup, setActivePopup] = useState<PopupType>(null);
  const [tempValue, setTempValue] = useState<string>('');
  const popupOpacity = useRef(new Animated.Value(0)).current;
  const popupScale = useRef(new Animated.Value(0.9)).current;

  const [now, setNow] = useState<Date>(new Date());

  useEffect(() => {
    const interval = setInterval(() => setNow(new Date()), 30000);
    return () => clearInterval(interval);
  }, []);

  const hoursToBed = Math.max(0, (bedtimeDate.getTime() - now.getTime()) / 3600000);
  const caffeineAtBedtime = getCaffeineLevel(hoursToBed, caffeineMg);
  const hoursToThreshold = caffeineClearanceHours;

  const caffeineAtBedtimeRounded = Math.round(caffeineAtBedtime);
  const caffeineHealthStatus = useMemo(() => {
    if (caffeineAtBedtimeRounded <= 25) {
      return { level: 'good' as const, color: Colors.coffeeGreen, bgColor: 'rgba(34, 197, 94, 0.10)', label: 'Low impact on sleep', description: 'This amount is unlikely to affect your sleep quality.' };
    } else if (caffeineAtBedtimeRounded <= 50) {
      return { level: 'moderate' as const, color: Colors.accent, bgColor: 'rgba(245, 166, 35, 0.10)', label: 'Moderate impact', description: 'May delay sleep onset and reduce sleep quality.' };
    } else {
      return { level: 'high' as const, color: Colors.accentWarm, bgColor: 'rgba(232, 116, 79, 0.10)', label: 'High impact on sleep', description: 'Likely to significantly disrupt your sleep.' };
    }
  }, [caffeineAtBedtimeRounded]);

  const latestDrinkTime = useMemo(() => {
    const hoursBeforeBed = hoursToThreshold;
    const latestMs = bedtimeDate.getTime() - hoursBeforeBed * 3600000;
    return new Date(latestMs);
  }, [bedtimeDate, hoursToThreshold]);

  const canStillDrink = latestDrinkTime.getTime() > now.getTime();
  const hoursUntilCutoff = Math.max(0, (latestDrinkTime.getTime() - now.getTime()) / 3600000);

  const graphWidth = Math.min(width - 40, 400);
  const graphHeight = 180;

  const handleSettingsPress = useCallback(() => {
    if (Platform.OS !== 'web') {
      Haptics.impactAsync(Haptics.ImpactFeedbackStyle.Light);
    }
    router.push('/settings' as never);
  }, [router]);

  const openPopup = useCallback((type: PopupType) => {
    if (Platform.OS !== 'web') {
      Haptics.impactAsync(Haptics.ImpactFeedbackStyle.Light);
    }
    if (type === 'caffeineMg') {
      setTempValue(String(caffeineMg));
    } else if (type === 'cutoffHours') {
      setTempValue(String(caffeineClearanceHours));
    }
    setActivePopup(type);
    Animated.parallel([
      Animated.timing(popupOpacity, { toValue: 1, duration: 200, useNativeDriver: true }),
      Animated.spring(popupScale, { toValue: 1, friction: 8, tension: 100, useNativeDriver: true }),
    ]).start();
  }, [caffeineMg, caffeineClearanceHours, popupOpacity, popupScale]);

  const closePopup = useCallback(() => {
    Animated.parallel([
      Animated.timing(popupOpacity, { toValue: 0, duration: 150, useNativeDriver: true }),
      Animated.timing(popupScale, { toValue: 0.9, duration: 150, useNativeDriver: true }),
    ]).start(() => {
      setActivePopup(null);
    });
  }, [popupOpacity, popupScale]);

  const savePopupValue = useCallback(() => {
    const num = parseFloat(tempValue);
    if (isNaN(num) || num <= 0) {
      closePopup();
      return;
    }
    if (activePopup === 'caffeineMg') {
      setCaffeineMg(Math.round(num));
    } else if (activePopup === 'cutoffHours') {
      setCaffeineClearanceHours(Math.round(num * 10) / 10);
    }
    if (Platform.OS !== 'web') {
      Haptics.notificationAsync(Haptics.NotificationFeedbackType.Success);
    }
    closePopup();
  }, [tempValue, activePopup, setCaffeineMg, setCaffeineClearanceHours, closePopup]);

  const adjustValue = useCallback((delta: number) => {
    if (Platform.OS !== 'web') {
      Haptics.impactAsync(Haptics.ImpactFeedbackStyle.Light);
    }
    const current = parseFloat(tempValue) || 0;
    const next = Math.max(activePopup === 'cutoffHours' ? 1 : 10, current + delta);
    setTempValue(String(activePopup === 'cutoffHours' ? Math.round(next * 10) / 10 : Math.round(next)));
  }, [tempValue, activePopup]);

  const handlePromptConfirm = useCallback((wakeH: number, wakeM: number, bedH: number, bedM: number) => {
    confirmDailyWakeTime(wakeH, wakeM, bedH, bedM);
  }, [confirmDailyWakeTime]);

  if (isLoading) {
    return (
      <View style={[styles.container, { paddingTop: insets.top }]}>
        <StatusBar barStyle="light-content" />
      </View>
    );
  }

  if (needsDailyWakeTime) {
    return (
      <WakeTimePrompt
        onConfirm={handlePromptConfirm}
        defaultWakeHour={wakeHour}
        defaultWakeMinute={wakeMinute}
        defaultBedHour={bedtimeHour}
        defaultBedMinute={bedtimeMinute}
      />
    );
  }

  return (
    <View style={[styles.container, { paddingTop: insets.top }]}>
      <StatusBar barStyle="light-content" />

      <ScrollView style={styles.scrollView} contentContainerStyle={styles.content} showsVerticalScrollIndicator={false}>
        <View style={styles.header}>
          <Pressable
            onPress={handleSettingsPress}
            style={({ pressed }) => [styles.headerLeft, pressed && styles.headerLeftPressed]}
            testID="bedtime-label"
          >
            <Moon size={16} color={Colors.accentCool} />
            <Text style={styles.headerLabel}>Bed at {formatTime(bedtimeDate)}</Text>
          </Pressable>
          <Pressable
            onPress={handleSettingsPress}
            style={({ pressed }) => [styles.settingsBtn, pressed && styles.settingsBtnPressed]}
            testID="caffeine-settings-button"
          >
            <Settings size={20} color={Colors.textSecondary} />
          </Pressable>
        </View>

        <View style={styles.heroSection}>
          <Text style={[styles.heroValue, { color: canStillDrink ? Colors.coffeeGreen : Colors.accentWarm }]}>
            {canStillDrink ? formatTime(latestDrinkTime) : 'Too late'}
          </Text>
          <Text style={styles.heroLabel}>
            {canStillDrink ? 'latest you can have coffee' : 'caffeine cutoff has passed'}
          </Text>
        </View>

        <View style={styles.graphCard}>
          <Text style={styles.graphTitle}>If you drink a cup now</Text>
          <CaffeineGraph
            bedtime={bedtimeDate}
            width={graphWidth}
            height={graphHeight}
            caffeineMg={caffeineMg}
            clearanceHours={caffeineClearanceHours}
          />
        </View>

        <View style={styles.legendRow}>
          <View style={styles.legendItem}>
            <View style={[styles.legendDot, { backgroundColor: Colors.coffeeBrown }]} />
            <Text style={styles.legendText}>Caffeine</Text>
          </View>
          <View style={styles.legendItem}>
            <View style={styles.legendGreenLine} />
            <Text style={styles.legendText}>Sleep-safe ({'\u2264'}25mg)</Text>
          </View>
          <View style={styles.legendItem}>
            <View style={[styles.legendDash, { backgroundColor: Colors.accentCool }]} />
            <Text style={styles.legendText}>Bedtime</Text>
          </View>
        </View>

        <View style={[styles.caffeineInfoBox, { borderColor: caffeineHealthStatus.color + '30' }]}>
          <View style={styles.caffeineInfoHeader}>
            <View style={[styles.caffeineInfoIconWrap, { backgroundColor: caffeineHealthStatus.bgColor }]}> 
              <Coffee size={16} color={caffeineHealthStatus.color} />
            </View>
            <View style={styles.caffeineInfoTextWrap}>
              <Text style={styles.caffeineInfoTitle}>If you have a coffee now</Text>
              <Text style={[styles.caffeineInfoLabel, { color: caffeineHealthStatus.color }]}>{caffeineHealthStatus.label}</Text>
            </View>
          </View>
          <View style={styles.caffeineInfoRow}>
            <View style={[styles.caffeineInfoBadge, { backgroundColor: caffeineHealthStatus.bgColor }]}> 
              <Text style={[styles.caffeineInfoBadgeValue, { color: caffeineHealthStatus.color }]}>{caffeineAtBedtimeRounded}mg</Text>
              <Text style={styles.caffeineInfoBadgeSub}>at bedtime</Text>
            </View>
            <Text style={styles.caffeineInfoDesc}>{caffeineHealthStatus.description}</Text>
          </View>
        </View>

        <View style={styles.statusSection}>
          {canStillDrink ? (
            <View style={styles.statusCard}>
              <View style={styles.statusIconGreen}>
                <Coffee size={24} color={Colors.coffeeGreen} />
              </View>
              <View style={styles.statusTextBlock}>
                <Text style={styles.statusTitleGreen}>You can still have coffee</Text>
                <Text style={styles.statusSubtitle}>
                  {hoursUntilCutoff >= 1
                    ? `${Math.floor(hoursUntilCutoff)}h ${Math.round((hoursUntilCutoff % 1) * 60)}m until your cutoff`
                    : `${Math.round(hoursUntilCutoff * 60)}m until your cutoff`}
                </Text>
              </View>
            </View>
          ) : (
            <View style={styles.statusCard}>
              <View style={styles.statusIconWarn}>
                <AlertTriangle size={24} color={Colors.accentWarm} />
              </View>
              <View style={styles.statusTextBlock}>
                <Text style={styles.statusTitleWarn}>Skip the caffeine</Text>
                <Text style={styles.statusSubtitle}>
                  A cup now would leave ~{Math.round(caffeineAtBedtime)}mg in your system at bedtime
                </Text>
              </View>
            </View>
          )}
        </View>

        <View style={styles.infoRow}>
          <View style={styles.infoChip}>
            <Text style={styles.infoChipLabel}>Half-life</Text>
            <Text style={styles.infoChipValue}>~5-6 hrs</Text>
          </View>
          <Pressable
            onPress={() => openPopup('caffeineMg')}
            style={({ pressed }) => [styles.infoChip, pressed && styles.infoChipPressed]}
          >
            <Text style={styles.infoChipLabel}>Cup of coffee</Text>
            <Text style={styles.infoChipValue}>~{caffeineMg}mg</Text>
          </Pressable>
          <Pressable
            onPress={() => openPopup('cutoffHours')}
            style={({ pressed }) => [styles.infoChip, pressed && styles.infoChipPressed]}
          >
            <Text style={styles.infoChipLabel}>Cutoff</Text>
            <Text style={styles.infoChipValue}>{caffeineClearanceHours}h before</Text>
          </Pressable>
        </View>
      </ScrollView>

      <Modal
        visible={activePopup !== null}
        transparent
        animationType="none"
        onRequestClose={closePopup}
        statusBarTranslucent
      >
        <Pressable style={styles.popupOverlay} onPress={closePopup}>
          <KeyboardAvoidingView behavior={RNPlatform.OS === 'ios' ? 'padding' : undefined}>
            <Animated.View
              style={[
                styles.popupContainer,
                { opacity: popupOpacity, transform: [{ scale: popupScale }] },
              ]}
            >
              <Pressable onPress={(e) => e.stopPropagation()}>
                <View style={styles.popupHeader}>
                  <Text style={styles.popupTitle}>
                    {activePopup === 'caffeineMg' ? 'Caffeine per cup' : 'Hours before bed'}
                  </Text>
                  <Pressable onPress={closePopup} style={styles.popupCloseBtn} hitSlop={8}>
                    <X size={18} color={Colors.textSecondary} />
                  </Pressable>
                </View>

                <Text style={styles.popupDescription}>
                  {activePopup === 'caffeineMg'
                    ? 'How much caffeine (mg) is in your typical cup of coffee?'
                    : 'The general recommendation is 6 hours minimum, but many sleep experts suggest 8\u201310 hours for optimal sleep quality.'}
                </Text>

                <View style={styles.popupStepper}>
                  <Pressable
                    onPress={() => adjustValue(activePopup === 'cutoffHours' ? -1 : -5)}
                    style={({ pressed }) => [styles.stepperBtn, pressed && styles.stepperBtnPressed]}
                  >
                    <Minus size={20} color={Colors.textPrimary} />
                  </Pressable>

                  <View style={styles.popupValueWrap}>
                    <TextInput
                      style={styles.popupValueInput}
                      value={tempValue}
                      onChangeText={setTempValue}
                      keyboardType="numeric"
                      selectTextOnFocus
                      testID="popup-value-input"
                    />
                    <Text style={styles.popupUnit}>
                      {activePopup === 'caffeineMg' ? 'mg' : 'hours'}
                    </Text>
                  </View>

                  <Pressable
                    onPress={() => adjustValue(activePopup === 'cutoffHours' ? 1 : 5)}
                    style={({ pressed }) => [styles.stepperBtn, pressed && styles.stepperBtnPressed]}
                  >
                    <Plus size={20} color={Colors.textPrimary} />
                  </Pressable>
                </View>

                <Pressable
                  onPress={savePopupValue}
                  style={({ pressed }) => [styles.popupSaveBtn, pressed && styles.popupSaveBtnPressed]}
                >
                  <Text style={styles.popupSaveBtnText}>Save</Text>
                </Pressable>
              </Pressable>
            </Animated.View>
          </KeyboardAvoidingView>
        </Pressable>
      </Modal>
    </View>
  );
}

const styles = StyleSheet.create({
  container: {
    flex: 1,
    backgroundColor: Colors.bg,
  },
  scrollView: {
    flex: 1,
  },
  content: {
    alignItems: 'center',
    paddingHorizontal: 20,
    paddingBottom: 32,
  },
  header: {
    flexDirection: 'row',
    alignItems: 'center',
    justifyContent: 'space-between',
    width: '100%',
    paddingVertical: 12,
    paddingHorizontal: 4,
  },
  headerLeft: {
    flexDirection: 'row',
    alignItems: 'center',
    gap: 8,
  },
  headerLeftPressed: {
    opacity: 0.6,
  },
  headerLabel: {
    color: Colors.textSecondary,
    fontSize: 14,
    fontWeight: '500' as const,
  },
  settingsBtn: {
    width: 40,
    height: 40,
    borderRadius: 20,
    backgroundColor: Colors.bgCard,
    alignItems: 'center',
    justifyContent: 'center',
  },
  settingsBtnPressed: {
    opacity: 0.6,
  },
  heroSection: {
    alignItems: 'center',
    marginTop: 8,
    marginBottom: 16,
  },
  heroValue: {
    fontSize: 44,
    fontWeight: '200' as const,
    letterSpacing: -1,
  },
  heroLabel: {
    fontSize: 12,
    color: Colors.textMuted,
    fontWeight: '500' as const,
    textTransform: 'uppercase' as const,
    letterSpacing: 2,
    marginTop: -2,
  },
  graphCard: {
    backgroundColor: Colors.bgCard,
    borderRadius: 20,
    padding: 16,
    paddingBottom: 8,
    borderWidth: 1,
    borderColor: Colors.border,
    alignItems: 'center',
  },
  graphTitle: {
    fontSize: 12,
    fontWeight: '600' as const,
    color: Colors.textSecondary,
    textTransform: 'uppercase' as const,
    letterSpacing: 1,
    marginBottom: 8,
    alignSelf: 'flex-start',
  },
  legendRow: {
    flexDirection: 'row',
    gap: 16,
    marginTop: 12,
    justifyContent: 'center',
  },
  legendItem: {
    flexDirection: 'row',
    alignItems: 'center',
    gap: 6,
  },
  legendDot: {
    width: 7,
    height: 7,
    borderRadius: 4,
  },
  legendGreenLine: {
    width: 14,
    height: 2.5,
    borderRadius: 2,
    backgroundColor: Colors.coffeeGreen,
    opacity: 0.6,
  },
  legendDash: {
    width: 14,
    height: 2,
    borderRadius: 1,
    opacity: 0.6,
  },
  legendText: {
    fontSize: 11,
    color: Colors.textMuted,
    fontWeight: '500' as const,
  },
  caffeineInfoBox: {
    width: '100%',
    backgroundColor: Colors.bgCard,
    borderRadius: 20,
    padding: 16,
    marginTop: 16,
    borderWidth: 1,
  },
  caffeineInfoHeader: {
    flexDirection: 'row',
    alignItems: 'center',
    gap: 12,
    marginBottom: 12,
  },
  caffeineInfoIconWrap: {
    width: 36,
    height: 36,
    borderRadius: 18,
    alignItems: 'center',
    justifyContent: 'center',
  },
  caffeineInfoTextWrap: {
    flex: 1,
  },
  caffeineInfoTitle: {
    fontSize: 13,
    fontWeight: '600' as const,
    color: Colors.textSecondary,
    marginBottom: 2,
  },
  caffeineInfoLabel: {
    fontSize: 15,
    fontWeight: '700' as const,
  },
  caffeineInfoRow: {
    flexDirection: 'row',
    alignItems: 'center',
    gap: 12,
  },
  caffeineInfoBadge: {
    borderRadius: 12,
    paddingVertical: 8,
    paddingHorizontal: 14,
    alignItems: 'center',
  },
  caffeineInfoBadgeValue: {
    fontSize: 20,
    fontWeight: '300' as const,
  },
  caffeineInfoBadgeSub: {
    fontSize: 10,
    fontWeight: '500' as const,
    color: Colors.textMuted,
    textTransform: 'uppercase' as const,
    letterSpacing: 0.5,
    marginTop: 1,
  },
  caffeineInfoDesc: {
    flex: 1,
    fontSize: 12,
    color: Colors.textSecondary,
    lineHeight: 17,
  },
  statusSection: {
    width: '100%',
    marginTop: 12,
  },
  statusCard: {
    backgroundColor: Colors.bgCard,
    borderRadius: 20,
    padding: 20,
    flexDirection: 'row',
    alignItems: 'center',
    gap: 16,
    borderWidth: 1,
    borderColor: Colors.border,
  },
  statusIconGreen: {
    width: 52,
    height: 52,
    borderRadius: 26,
    backgroundColor: 'rgba(34, 197, 94, 0.12)',
    alignItems: 'center',
    justifyContent: 'center',
  },
  statusIconWarn: {
    width: 52,
    height: 52,
    borderRadius: 26,
    backgroundColor: 'rgba(232, 116, 79, 0.12)',
    alignItems: 'center',
    justifyContent: 'center',
  },
  statusTextBlock: {
    flex: 1,
  },
  statusTitleGreen: {
    fontSize: 17,
    fontWeight: '600' as const,
    color: Colors.coffeeGreen,
    marginBottom: 4,
  },
  statusTitleWarn: {
    fontSize: 17,
    fontWeight: '600' as const,
    color: Colors.accentWarm,
    marginBottom: 4,
  },
  statusSubtitle: {
    fontSize: 13,
    color: Colors.textSecondary,
    lineHeight: 18,
  },
  infoRow: {
    flexDirection: 'row',
    gap: 10,
    marginTop: 16,
    width: '100%',
  },
  infoChip: {
    flex: 1,
    backgroundColor: Colors.bgCard,
    borderRadius: 14,
    padding: 12,
    alignItems: 'center',
    borderWidth: 1,
    borderColor: Colors.border,
  },
  infoChipLabel: {
    fontSize: 10,
    fontWeight: '500' as const,
    color: Colors.textMuted,
    textTransform: 'uppercase' as const,
    letterSpacing: 0.5,
    marginBottom: 4,
  },
  infoChipPressed: {
    opacity: 0.6,
  },
  infoChipValue: {
    fontSize: 16,
    fontWeight: '300' as const,
    color: Colors.textPrimary,
  },
  popupOverlay: {
    flex: 1,
    backgroundColor: 'rgba(0,0,0,0.6)',
    justifyContent: 'center',
    alignItems: 'center',
    padding: 32,
  },
  popupContainer: {
    backgroundColor: Colors.bgCard,
    borderRadius: 24,
    padding: 24,
    width: 300,
    borderWidth: 1,
    borderColor: Colors.border,
  },
  popupHeader: {
    flexDirection: 'row',
    alignItems: 'center',
    justifyContent: 'space-between',
    marginBottom: 8,
  },
  popupTitle: {
    fontSize: 18,
    fontWeight: '600' as const,
    color: Colors.textPrimary,
  },
  popupCloseBtn: {
    width: 32,
    height: 32,
    borderRadius: 16,
    backgroundColor: Colors.surface,
    alignItems: 'center',
    justifyContent: 'center',
  },
  popupDescription: {
    fontSize: 13,
    color: Colors.textSecondary,
    lineHeight: 18,
    marginBottom: 20,
  },
  popupStepper: {
    flexDirection: 'row',
    alignItems: 'center',
    justifyContent: 'center',
    gap: 16,
    marginBottom: 24,
  },
  stepperBtn: {
    width: 44,
    height: 44,
    borderRadius: 22,
    backgroundColor: Colors.surface,
    alignItems: 'center',
    justifyContent: 'center',
  },
  stepperBtnPressed: {
    opacity: 0.6,
  },
  popupValueWrap: {
    alignItems: 'center',
    minWidth: 80,
  },
  popupValueInput: {
    fontSize: 32,
    fontWeight: '300' as const,
    color: Colors.textPrimary,
    textAlign: 'center' as const,
    minWidth: 80,
    padding: 0,
  },
  popupUnit: {
    fontSize: 12,
    color: Colors.textMuted,
    fontWeight: '500' as const,
    marginTop: 2,
  },
  popupSaveBtn: {
    backgroundColor: Colors.accentCool,
    borderRadius: 14,
    paddingVertical: 14,
    alignItems: 'center',
  },
  popupSaveBtnPressed: {
    opacity: 0.8,
  },
  popupSaveBtnText: {
    fontSize: 16,
    fontWeight: '600' as const,
    color: '#FFFFFF',
  },
});
