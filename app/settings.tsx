import React, { useState, useCallback } from 'react';
import {
  View,
  Text,
  StyleSheet,
  Pressable,
  ScrollView,
  Platform,
} from 'react-native';
import { useSafeAreaInsets } from 'react-native-safe-area-context';
import { useRouter } from 'expo-router';
import { Stack } from 'expo-router';
import { Clock, Coffee, ChevronUp, ChevronDown, Info, X, Moon, Timer, Minus, Plus } from 'lucide-react-native';
import * as Haptics from 'expo-haptics';
import { useWakeTime } from '@/hooks/useWakeTime';
import Colors from '@/constants/colors';

const DELAY_OPTIONS = [60, 90, 120] as const;

export default function SettingsScreen() {
  const insets = useSafeAreaInsets();
  const router = useRouter();
  const {
    wakeHour,
    wakeMinute,
    bedtimeHour,
    bedtimeMinute,
    caffeineDelay,
    caffeineClearanceHours,
    caffeineMg,
    setWakeTime,
    setBedtime,
    setCaffeineDelay,
    setCaffeineClearanceHours,
    setCaffeineMg,
  } = useWakeTime();

  const [editHour, setEditHour] = useState<number>(wakeHour);
  const [editMinute, setEditMinute] = useState<number>(wakeMinute);
  const [editBedHour, setEditBedHour] = useState<number>(bedtimeHour);
  const [editBedMinute, setEditBedMinute] = useState<number>(bedtimeMinute);

  const adjustHour = useCallback((delta: number) => {
    if (Platform.OS !== 'web') {
      Haptics.impactAsync(Haptics.ImpactFeedbackStyle.Light);
    }
    setEditHour((prev) => {
      const next = (prev + delta + 24) % 24;
      setWakeTime(next, editMinute);
      return next;
    });
  }, [editMinute, setWakeTime]);

  const adjustMinute = useCallback((delta: number) => {
    if (Platform.OS !== 'web') {
      Haptics.impactAsync(Haptics.ImpactFeedbackStyle.Light);
    }
    setEditMinute((prev) => {
      const next = (prev + delta + 60) % 60;
      setWakeTime(editHour, next);
      return next;
    });
  }, [editHour, setWakeTime]);

  const adjustBedHour = useCallback((delta: number) => {
    if (Platform.OS !== 'web') {
      Haptics.impactAsync(Haptics.ImpactFeedbackStyle.Light);
    }
    setEditBedHour((prev) => {
      const next = (prev + delta + 24) % 24;
      setBedtime(next, editBedMinute);
      return next;
    });
  }, [editBedMinute, setBedtime]);

  const adjustBedMinute = useCallback((delta: number) => {
    if (Platform.OS !== 'web') {
      Haptics.impactAsync(Haptics.ImpactFeedbackStyle.Light);
    }
    setEditBedMinute((prev) => {
      const next = (prev + delta + 60) % 60;
      setBedtime(editBedHour, next);
      return next;
    });
  }, [editBedHour, setBedtime]);

  const handleDelaySelect = useCallback((delay: number) => {
    if (Platform.OS !== 'web') {
      Haptics.impactAsync(Haptics.ImpactFeedbackStyle.Medium);
    }
    setCaffeineDelay(delay);
  }, [setCaffeineDelay]);

  const adjustClearanceHours = useCallback((delta: number) => {
    if (Platform.OS !== 'web') {
      Haptics.impactAsync(Haptics.ImpactFeedbackStyle.Light);
    }
    const next = Math.max(1, Math.min(10, caffeineClearanceHours + delta));
    setCaffeineClearanceHours(next);
  }, [caffeineClearanceHours, setCaffeineClearanceHours]);

  const adjustCaffeineMg = useCallback((delta: number) => {
    if (Platform.OS !== 'web') {
      Haptics.impactAsync(Haptics.ImpactFeedbackStyle.Light);
    }
    const next = Math.max(20, Math.min(300, caffeineMg + delta));
    setCaffeineMg(next);
  }, [caffeineMg, setCaffeineMg]);

  const handleDismiss = useCallback(() => {
    if (Platform.OS !== 'web') {
      Haptics.impactAsync(Haptics.ImpactFeedbackStyle.Light);
    }
    router.back();
  }, [router]);

  const displayHour = editHour % 12 || 12;
  const ampm = editHour >= 12 ? 'PM' : 'AM';
  const displayBedHour = editBedHour % 12 || 12;
  const bedAmpm = editBedHour >= 12 ? 'PM' : 'AM';

  const toggleAmPm = useCallback(() => {
    if (Platform.OS !== 'web') {
      Haptics.impactAsync(Haptics.ImpactFeedbackStyle.Light);
    }
    const newHour = (editHour + 12) % 24;
    setEditHour(newHour);
    setWakeTime(newHour, editMinute);
  }, [editHour, editMinute, setWakeTime]);

  const toggleBedAmPm = useCallback(() => {
    if (Platform.OS !== 'web') {
      Haptics.impactAsync(Haptics.ImpactFeedbackStyle.Light);
    }
    const newHour = (editBedHour + 12) % 24;
    setEditBedHour(newHour);
    setBedtime(newHour, editBedMinute);
  }, [editBedHour, editBedMinute, setBedtime]);

  return (
    <>
      <Stack.Screen
        options={{
          headerShown: true,
          headerTitle: 'Settings',
          headerStyle: { backgroundColor: Colors.bgCard },
          headerTintColor: Colors.textPrimary,
          headerBackVisible: false,
          headerLeft: () => (
            <Pressable
              onPress={handleDismiss}
              style={({ pressed }) => [styles.closeBtn, pressed && styles.closeBtnPressed]}
              hitSlop={12}
            >
              <X size={22} color={Colors.textPrimary} />
            </Pressable>
          ),
          headerRight: () => null,
        }}
      />
      <ScrollView
        style={styles.container}
        contentContainerStyle={[styles.contentContainer, { paddingBottom: insets.bottom + 20 }]}
      >
        <View style={styles.section}>
            <View style={styles.sectionHeader}>
              <Clock size={18} color={Colors.accent} />
              <Text style={styles.sectionTitle}>Wake-Up Time</Text>
            </View>
            <Text style={styles.sectionDescription}>
              Set the time you woke up today. This determines your cortisol curve and caffeine window.
            </Text>

            <View style={styles.timePickerCard}>
              <View style={styles.timePickerRow}>
                <View style={styles.timeColumn}>
                  <Pressable
                    onPress={() => adjustHour(1)}
                    style={({ pressed }) => [styles.arrowBtn, pressed && styles.arrowBtnPressed]}
                    testID="hour-up"
                  >
                    <ChevronUp size={24} color={Colors.textSecondary} />
                  </Pressable>
                  <Text style={styles.timeDigit}>{displayHour.toString().padStart(2, '0')}</Text>
                  <Pressable
                    onPress={() => adjustHour(-1)}
                    style={({ pressed }) => [styles.arrowBtn, pressed && styles.arrowBtnPressed]}
                    testID="hour-down"
                  >
                    <ChevronDown size={24} color={Colors.textSecondary} />
                  </Pressable>
                </View>

                <Text style={styles.timeSeparator}>:</Text>

                <View style={styles.timeColumn}>
                  <Pressable
                    onPress={() => adjustMinute(5)}
                    style={({ pressed }) => [styles.arrowBtn, pressed && styles.arrowBtnPressed]}
                    testID="minute-up"
                  >
                    <ChevronUp size={24} color={Colors.textSecondary} />
                  </Pressable>
                  <Text style={styles.timeDigit}>{editMinute.toString().padStart(2, '0')}</Text>
                  <Pressable
                    onPress={() => adjustMinute(-5)}
                    style={({ pressed }) => [styles.arrowBtn, pressed && styles.arrowBtnPressed]}
                    testID="minute-down"
                  >
                    <ChevronDown size={24} color={Colors.textSecondary} />
                  </Pressable>
                </View>

                <Pressable
                  onPress={toggleAmPm}
                  style={({ pressed }) => [styles.ampmBtn, pressed && styles.ampmBtnPressed]}
                  testID="ampm-toggle"
                >
                  <Text style={styles.ampmText}>{ampm}</Text>
                </Pressable>
              </View>
            </View>
        </View>

        <View style={styles.section}>
          <View style={styles.sectionHeader}>
            <Moon size={18} color={Colors.accentCool} />
            <Text style={styles.sectionTitle}>Bedtime</Text>
          </View>
          <Text style={styles.sectionDescription}>
            When do you want to go to sleep? This is used to calculate your caffeine cutoff time.
          </Text>

          <View style={styles.timePickerCard}>
            <View style={styles.timePickerRow}>
              <View style={styles.timeColumn}>
                <Pressable
                  onPress={() => adjustBedHour(1)}
                  style={({ pressed }) => [styles.arrowBtn, pressed && styles.arrowBtnPressed]}
                  testID="bed-hour-up"
                >
                  <ChevronUp size={24} color={Colors.textSecondary} />
                </Pressable>
                <Text style={styles.timeDigit}>{displayBedHour.toString().padStart(2, '0')}</Text>
                <Pressable
                  onPress={() => adjustBedHour(-1)}
                  style={({ pressed }) => [styles.arrowBtn, pressed && styles.arrowBtnPressed]}
                  testID="bed-hour-down"
                >
                  <ChevronDown size={24} color={Colors.textSecondary} />
                </Pressable>
              </View>

              <Text style={styles.timeSeparator}>:</Text>

              <View style={styles.timeColumn}>
                <Pressable
                  onPress={() => adjustBedMinute(5)}
                  style={({ pressed }) => [styles.arrowBtn, pressed && styles.arrowBtnPressed]}
                  testID="bed-minute-up"
                >
                  <ChevronUp size={24} color={Colors.textSecondary} />
                </Pressable>
                <Text style={styles.timeDigit}>{editBedMinute.toString().padStart(2, '0')}</Text>
                <Pressable
                  onPress={() => adjustBedMinute(-5)}
                  style={({ pressed }) => [styles.arrowBtn, pressed && styles.arrowBtnPressed]}
                  testID="bed-minute-down"
                >
                  <ChevronDown size={24} color={Colors.textSecondary} />
                </Pressable>
              </View>

              <Pressable
                onPress={toggleBedAmPm}
                style={({ pressed }) => [styles.ampmBtn, pressed && styles.ampmBtnPressed]}
                testID="bed-ampm-toggle"
              >
                <Text style={styles.ampmText}>{bedAmpm}</Text>
              </Pressable>
            </View>
          </View>
        </View>

        <View style={styles.section}>
          <View style={styles.sectionHeader}>
            <Coffee size={18} color={Colors.coffeeBrown} />
            <Text style={styles.sectionTitle}>Caffeine Delay</Text>
          </View>
          <Text style={styles.sectionDescription}>
            How long after waking should you wait before having caffeine? Andrew Huberman recommends 90–120 minutes.
          </Text>

          <View style={styles.delayOptions}>
            {DELAY_OPTIONS.map((option) => {
              const isSelected = caffeineDelay === option;
              return (
                <Pressable
                  key={option}
                  onPress={() => handleDelaySelect(option)}
                  style={({ pressed }) => [
                    styles.delayOption,
                    isSelected && styles.delayOptionSelected,
                    pressed && styles.delayOptionPressed,
                  ]}
                  testID={`delay-${option}`}
                >
                  <Text style={[styles.delayOptionValue, isSelected && styles.delayOptionValueSelected]}>
                    {option}
                  </Text>
                  <Text style={[styles.delayOptionUnit, isSelected && styles.delayOptionUnitSelected]}>
                    min
                  </Text>
                </Pressable>
              );
            })}
          </View>
        </View>

        <View style={styles.section}>
          <View style={styles.sectionHeader}>
            <Timer size={18} color={Colors.accentWarm} />
            <Text style={styles.sectionTitle}>Caffeine Clearance</Text>
          </View>
          <Text style={styles.sectionDescription}>
            The general recommendation is 6 hours minimum, but many sleep experts suggest 8–10 hours for optimal sleep quality.
          </Text>

          <View style={styles.stepperCard}>
            <Pressable
              onPress={() => adjustClearanceHours(-1)}
              style={({ pressed }) => [styles.stepperBtn, pressed && styles.stepperBtnPressed, caffeineClearanceHours <= 6 && styles.stepperBtnDisabled]}
              disabled={caffeineClearanceHours <= 1}
              testID="clearance-down"
            >
              <Minus size={20} color={caffeineClearanceHours <= 1 ? Colors.textMuted : Colors.textSecondary} />
            </Pressable>
            <View style={styles.stepperValueWrap}>
              <Text style={styles.stepperValue}>{caffeineClearanceHours}</Text>
              <Text style={styles.stepperUnit}>hours before bed</Text>
            </View>
            <Pressable
              onPress={() => adjustClearanceHours(1)}
              style={({ pressed }) => [styles.stepperBtn, pressed && styles.stepperBtnPressed, caffeineClearanceHours >= 10 && styles.stepperBtnDisabled]}
              disabled={caffeineClearanceHours >= 10}
              testID="clearance-up"
            >
              <Plus size={20} color={caffeineClearanceHours >= 10 ? Colors.textMuted : Colors.textSecondary} />
            </Pressable>
          </View>
        </View>

        <View style={styles.section}>
          <View style={styles.sectionHeader}>
            <Coffee size={18} color={Colors.coffeeBrown} />
            <Text style={styles.sectionTitle}>Caffeine per Cup</Text>
          </View>
          <Text style={styles.sectionDescription}>
            Adjust based on your typical drink. A standard cup of coffee is ~95mg, espresso ~63mg, tea ~47mg.
          </Text>

          <View style={styles.stepperCard}>
            <Pressable
              onPress={() => adjustCaffeineMg(-5)}
              style={({ pressed }) => [styles.stepperBtn, pressed && styles.stepperBtnPressed, caffeineMg <= 20 && styles.stepperBtnDisabled]}
              disabled={caffeineMg <= 20}
              testID="mg-down"
            >
              <Minus size={20} color={caffeineMg <= 20 ? Colors.textMuted : Colors.textSecondary} />
            </Pressable>
            <View style={styles.stepperValueWrap}>
              <Text style={styles.stepperValue}>{caffeineMg}</Text>
              <Text style={styles.stepperUnit}>mg</Text>
            </View>
            <Pressable
              onPress={() => adjustCaffeineMg(5)}
              style={({ pressed }) => [styles.stepperBtn, pressed && styles.stepperBtnPressed, caffeineMg >= 300 && styles.stepperBtnDisabled]}
              disabled={caffeineMg >= 300}
              testID="mg-up"
            >
              <Plus size={20} color={caffeineMg >= 300 ? Colors.textMuted : Colors.textSecondary} />
            </Pressable>
          </View>
        </View>

        <View style={styles.infoCard}>
          <Info size={16} color={Colors.accentCool} />
          <Text style={styles.infoText}>
            Cortisol naturally peaks 30–45 minutes after waking (the Cortisol Awakening Response). Drinking caffeine during this peak can blunt your body's natural wake-up signal and increase afternoon fatigue.
          </Text>
        </View>
      </ScrollView>
    </>
  );
}

const styles = StyleSheet.create({
  container: {
    flex: 1,
    backgroundColor: Colors.bg,
  },
  contentContainer: {
    padding: 20,
    gap: 28,
  },
  closeBtn: {
    width: 36,
    height: 36,
    borderRadius: 18,
    backgroundColor: Colors.surface,
    alignItems: 'center',
    justifyContent: 'center',
  },
  closeBtnPressed: {
    opacity: 0.6,
  },
  section: {
    gap: 12,
  },
  sectionHeader: {
    flexDirection: 'row',
    alignItems: 'center',
    gap: 8,
  },
  sectionTitle: {
    fontSize: 17,
    fontWeight: '600' as const,
    color: Colors.textPrimary,
  },
  sectionDescription: {
    fontSize: 14,
    color: Colors.textSecondary,
    lineHeight: 20,
  },
  timePickerCard: {
    backgroundColor: Colors.bgCard,
    borderRadius: 20,
    padding: 24,
    borderWidth: 1,
    borderColor: Colors.border,
    alignItems: 'center',
  },
  timePickerRow: {
    flexDirection: 'row',
    alignItems: 'center',
    gap: 8,
  },
  timeColumn: {
    alignItems: 'center',
    gap: 4,
  },
  arrowBtn: {
    width: 48,
    height: 40,
    borderRadius: 12,
    backgroundColor: Colors.surface,
    alignItems: 'center',
    justifyContent: 'center',
  },
  arrowBtnPressed: {
    opacity: 0.6,
  },
  timeDigit: {
    fontSize: 48,
    fontWeight: '200' as const,
    color: Colors.textPrimary,
    fontVariant: ['tabular-nums'],
    minWidth: 72,
    textAlign: 'center' as const,
  },
  timeSeparator: {
    fontSize: 40,
    fontWeight: '200' as const,
    color: Colors.textMuted,
    marginBottom: 4,
  },
  ampmBtn: {
    backgroundColor: Colors.surface,
    borderRadius: 12,
    paddingHorizontal: 14,
    paddingVertical: 10,
    marginLeft: 8,
  },
  ampmBtnPressed: {
    opacity: 0.6,
  },
  ampmText: {
    fontSize: 16,
    fontWeight: '600' as const,
    color: Colors.accent,
  },
  delayOptions: {
    flexDirection: 'row',
    gap: 12,
  },
  delayOption: {
    flex: 1,
    backgroundColor: Colors.bgCard,
    borderRadius: 16,
    paddingVertical: 20,
    alignItems: 'center',
    borderWidth: 1.5,
    borderColor: Colors.border,
  },
  delayOptionSelected: {
    borderColor: Colors.coffeeBrown,
    backgroundColor: 'rgba(212, 145, 92, 0.08)',
  },
  delayOptionPressed: {
    opacity: 0.7,
  },
  delayOptionValue: {
    fontSize: 28,
    fontWeight: '300' as const,
    color: Colors.textSecondary,
  },
  delayOptionValueSelected: {
    color: Colors.coffeeBrown,
  },
  delayOptionUnit: {
    fontSize: 12,
    color: Colors.textMuted,
    fontWeight: '500' as const,
    textTransform: 'uppercase' as const,
    marginTop: 2,
  },
  delayOptionUnitSelected: {
    color: Colors.coffeeBrown,
  },
  infoCard: {
    flexDirection: 'row',
    backgroundColor: 'rgba(74, 144, 217, 0.08)',
    borderRadius: 16,
    padding: 16,
    gap: 12,
    alignItems: 'flex-start',
    borderWidth: 1,
    borderColor: 'rgba(74, 144, 217, 0.15)',
  },
  infoText: {
    flex: 1,
    fontSize: 13,
    color: Colors.textSecondary,
    lineHeight: 19,
  },
  stepperCard: {
    backgroundColor: Colors.bgCard,
    borderRadius: 20,
    padding: 16,
    borderWidth: 1,
    borderColor: Colors.border,
    flexDirection: 'row',
    alignItems: 'center',
    justifyContent: 'space-between',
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
  stepperBtnDisabled: {
    opacity: 0.35,
  },
  stepperValueWrap: {
    alignItems: 'center',
  },
  stepperValue: {
    fontSize: 36,
    fontWeight: '200' as const,
    color: Colors.textPrimary,
    fontVariant: ['tabular-nums'],
  },
  stepperUnit: {
    fontSize: 12,
    color: Colors.textMuted,
    fontWeight: '500' as const,
    marginTop: -2,
  },
});
