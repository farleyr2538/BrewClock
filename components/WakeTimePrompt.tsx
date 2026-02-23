import React, { useState, useEffect, useCallback } from 'react';
import {
  View,
  Text,
  StyleSheet,
  Pressable,
  Animated,
  StatusBar,
  Platform,
} from 'react-native';
import { useSafeAreaInsets } from 'react-native-safe-area-context';
import { ChevronUp, ChevronDown, AlarmClock, Sun } from 'lucide-react-native';
import * as Haptics from 'expo-haptics';
import Colors from '@/constants/colors';

interface TimePicker {
  hour: number;
  minute: number;
}

function TimePickerControl({
  value,
  onChange,
  label,
}: {
  value: TimePicker;
  onChange: (h: number, m: number) => void;
  label: string;
}) {
  const displayHour = value.hour % 12 || 12;
  const ampm = value.hour >= 12 ? 'PM' : 'AM';

  const incrementHour = useCallback(() => {
    if (Platform.OS !== 'web') Haptics.selectionAsync();
    onChange((value.hour + 1) % 24, value.minute);
  }, [value, onChange]);

  const decrementHour = useCallback(() => {
    if (Platform.OS !== 'web') Haptics.selectionAsync();
    onChange((value.hour - 1 + 24) % 24, value.minute);
  }, [value, onChange]);

  const incrementMinute = useCallback(() => {
    if (Platform.OS !== 'web') Haptics.selectionAsync();
    onChange(value.hour, (value.minute + 5) % 60);
  }, [value, onChange]);

  const decrementMinute = useCallback(() => {
    if (Platform.OS !== 'web') Haptics.selectionAsync();
    onChange(value.hour, (value.minute - 5 + 60) % 60);
  }, [value, onChange]);

  const toggleAmPm = useCallback(() => {
    if (Platform.OS !== 'web') Haptics.selectionAsync();
    onChange((value.hour + 12) % 24, value.minute);
  }, [value, onChange]);

  return (
    <View style={styles.timePickerBlock}>
      <Text style={styles.timePickerLabel}>{label}</Text>
      <View style={styles.pickerContainer}>
        <View style={styles.pickerColumn}>
          <Pressable onPress={incrementHour} style={({ pressed }) => [styles.chevronBtn, pressed && styles.chevronPressed]}>
            <ChevronUp size={22} color={Colors.textSecondary} />
          </Pressable>
          <Text style={styles.pickerValue}>{displayHour}</Text>
          <Pressable onPress={decrementHour} style={({ pressed }) => [styles.chevronBtn, pressed && styles.chevronPressed]}>
            <ChevronDown size={22} color={Colors.textSecondary} />
          </Pressable>
        </View>

        <Text style={styles.pickerColon}>:</Text>

        <View style={styles.pickerColumn}>
          <Pressable onPress={incrementMinute} style={({ pressed }) => [styles.chevronBtn, pressed && styles.chevronPressed]}>
            <ChevronUp size={22} color={Colors.textSecondary} />
          </Pressable>
          <Text style={styles.pickerValue}>{String(value.minute).padStart(2, '0')}</Text>
          <Pressable onPress={decrementMinute} style={({ pressed }) => [styles.chevronBtn, pressed && styles.chevronPressed]}>
            <ChevronDown size={22} color={Colors.textSecondary} />
          </Pressable>
        </View>

        <Pressable onPress={toggleAmPm} style={({ pressed }) => [styles.ampmBtn, pressed && styles.ampmBtnPressed]}>
          <Text style={styles.ampmText}>{ampm}</Text>
        </Pressable>
      </View>
    </View>
  );
}

interface WakeTimePromptProps {
  onConfirm: (wakeH: number, wakeM: number, bedH: number, bedM: number) => void;
  defaultWakeHour?: number;
  defaultWakeMinute?: number;
  defaultBedHour?: number;
  defaultBedMinute?: number;
}

export default function WakeTimePrompt({
  onConfirm,
  defaultWakeHour = 8,
  defaultWakeMinute = 0,
  defaultBedHour = 22,
  defaultBedMinute = 30,
}: WakeTimePromptProps) {
  const insets = useSafeAreaInsets();
  const [wakeHour, setWakeHour] = useState<number>(defaultWakeHour);
  const [wakeMinute, setWakeMinute] = useState<number>(defaultWakeMinute);
  const [bedHour, setBedHour] = useState<number>(defaultBedHour);
  const [bedMinute, setBedMinute] = useState<number>(defaultBedMinute);
  const [fadeAnim] = useState(() => new Animated.Value(0));
  const [slideAnim] = useState(() => new Animated.Value(30));

  useEffect(() => {
    Animated.parallel([
      Animated.timing(fadeAnim, { toValue: 1, duration: 600, useNativeDriver: true }),
      Animated.timing(slideAnim, { toValue: 0, duration: 600, useNativeDriver: true }),
    ]).start();
  }, [fadeAnim, slideAnim]);

  const handleWakeChange = useCallback((h: number, m: number) => {
    setWakeHour(h);
    setWakeMinute(m);
  }, []);

  const handleBedChange = useCallback((h: number, m: number) => {
    setBedHour(h);
    setBedMinute(m);
  }, []);

  const handleConfirm = useCallback(() => {
    if (Platform.OS !== 'web') Haptics.impactAsync(Haptics.ImpactFeedbackStyle.Medium);
    onConfirm(wakeHour, wakeMinute, bedHour, bedMinute);
  }, [wakeHour, wakeMinute, bedHour, bedMinute, onConfirm]);

  const now = new Date();
  const hour = now.getHours();
  const greeting = hour < 12 ? 'Good morning' : hour < 17 ? 'Good afternoon' : 'Good evening';

  return (
    <View style={[styles.container, { paddingTop: insets.top, paddingBottom: insets.bottom }]}>
      <StatusBar barStyle="light-content" />
      <Animated.View style={[styles.content, { opacity: fadeAnim, transform: [{ translateY: slideAnim }] }]}>
        <View style={styles.iconRow}>
          <View style={styles.iconCircle}>
            <AlarmClock size={28} color={Colors.accent} />
          </View>
        </View>

        <Text style={styles.greeting}>{greeting}</Text>
        <Text style={styles.question}>Set up your day</Text>

        <View style={styles.pickersRow}>
          <TimePickerControl
            value={{ hour: wakeHour, minute: wakeMinute }}
            onChange={handleWakeChange}
            label="Woke up at"
          />
          <View style={styles.pickerDivider} />
          <TimePickerControl
            value={{ hour: bedHour, minute: bedMinute }}
            onChange={handleBedChange}
            label="Bedtime"
          />
        </View>

        <Pressable
          onPress={handleConfirm}
          style={({ pressed }) => [styles.confirmBtn, pressed && styles.confirmBtnPressed]}
          testID="confirm-wake-time"
        >
          <Sun size={18} color={Colors.bg} />
          <Text style={styles.confirmText}>Start my day</Text>
        </Pressable>
      </Animated.View>
    </View>
  );
}

const styles = StyleSheet.create({
  container: {
    flex: 1,
    backgroundColor: Colors.bg,
    justifyContent: 'center',
    alignItems: 'center',
  },
  content: {
    alignItems: 'center',
    paddingHorizontal: 24,
    width: '100%',
  },
  iconRow: {
    marginBottom: 20,
  },
  iconCircle: {
    width: 64,
    height: 64,
    borderRadius: 32,
    backgroundColor: 'rgba(245, 166, 35, 0.1)',
    alignItems: 'center',
    justifyContent: 'center',
    borderWidth: 1,
    borderColor: 'rgba(245, 166, 35, 0.15)',
  },
  greeting: {
    fontSize: 26,
    fontWeight: '300' as const,
    color: Colors.textPrimary,
    marginBottom: 6,
  },
  question: {
    fontSize: 15,
    color: Colors.textSecondary,
    marginBottom: 28,
    fontWeight: '400' as const,
  },
  pickersRow: {
    width: '100%',
    gap: 16,
    marginBottom: 32,
  },
  pickerDivider: {
    height: 1,
    backgroundColor: Colors.border,
    marginHorizontal: 20,
  },
  timePickerBlock: {
    alignItems: 'center',
    gap: 10,
  },
  timePickerLabel: {
    fontSize: 13,
    fontWeight: '500' as const,
    color: Colors.textSecondary,
    textTransform: 'uppercase' as const,
    letterSpacing: 1,
  },
  pickerContainer: {
    flexDirection: 'row',
    alignItems: 'center',
    gap: 6,
  },
  pickerColumn: {
    alignItems: 'center',
    gap: 2,
  },
  chevronBtn: {
    width: 44,
    height: 32,
    alignItems: 'center',
    justifyContent: 'center',
    borderRadius: 10,
  },
  chevronPressed: {
    backgroundColor: Colors.bgCard,
  },
  pickerValue: {
    fontSize: 40,
    fontWeight: '200' as const,
    color: Colors.textPrimary,
    fontVariant: ['tabular-nums'],
    minWidth: 56,
    textAlign: 'center' as const,
  },
  pickerColon: {
    fontSize: 36,
    fontWeight: '200' as const,
    color: Colors.textMuted,
    marginBottom: 4,
  },
  ampmBtn: {
    backgroundColor: Colors.bgCard,
    borderRadius: 12,
    paddingHorizontal: 12,
    paddingVertical: 8,
    marginLeft: 6,
    borderWidth: 1,
    borderColor: Colors.border,
  },
  ampmBtnPressed: {
    opacity: 0.6,
  },
  ampmText: {
    fontSize: 14,
    fontWeight: '600' as const,
    color: Colors.accent,
  },
  confirmBtn: {
    flexDirection: 'row',
    alignItems: 'center',
    gap: 10,
    backgroundColor: Colors.accent,
    paddingVertical: 16,
    paddingHorizontal: 36,
    borderRadius: 16,
    width: '100%',
    justifyContent: 'center',
  },
  confirmBtnPressed: {
    opacity: 0.8,
    transform: [{ scale: 0.98 }],
  },
  confirmText: {
    fontSize: 17,
    fontWeight: '600' as const,
    color: Colors.bg,
  },
});
