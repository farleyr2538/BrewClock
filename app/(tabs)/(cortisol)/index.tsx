import React, { useState, useEffect, useCallback, useRef } from 'react';
import {
  View,
  Text,
  StyleSheet,
  Pressable,
  useWindowDimensions,
  Animated,
  StatusBar,
} from 'react-native';
import { useSafeAreaInsets } from 'react-native-safe-area-context';
import { useRouter } from 'expo-router';
import { Settings, Coffee, Sun, Clock } from 'lucide-react-native';
import * as Haptics from 'expo-haptics';
import { Platform } from 'react-native';
import CortisolGraph, { getCortisolLevel, getCaffeineColor } from '@/components/CortisolGraph';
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

function formatCountdown(ms: number): { hours: string; minutes: string; seconds: string } {
  if (ms <= 0) return { hours: '0', minutes: '00', seconds: '00' };
  const totalSeconds = Math.floor(ms / 1000);
  const hours = Math.floor(totalSeconds / 3600);
  const minutes = Math.floor((totalSeconds % 3600) / 60);
  const seconds = totalSeconds % 60;
  return {
    hours: hours.toString(),
    minutes: minutes.toString().padStart(2, '0'),
    seconds: seconds.toString().padStart(2, '0'),
  };
}

export default function CortisolScreen() {
  const insets = useSafeAreaInsets();
  const router = useRouter();
  const { width } = useWindowDimensions();
  const { wakeHour, wakeMinute, bedtimeHour, bedtimeMinute, wakeTimeDate, caffeineTimeDate, isLoading, needsDailyWakeTime, confirmDailyWakeTime } = useWakeTime();

  const [now, setNow] = useState<Date>(new Date());
  const [showingPrompt, setShowingPrompt] = useState<boolean>(false);
  const [justDismissedPrompt, setJustDismissedPrompt] = useState<boolean>(false);
  const [fadeAnim] = useState(() => new Animated.Value(0));
  const [mainFadeAnim] = useState(() => new Animated.Value(0));
  const [mainSlideAnim] = useState(() => new Animated.Value(40));
  const [mainScaleAnim] = useState(() => new Animated.Value(0.96));
  const promptExitAnim = useRef(new Animated.Value(1)).current;
  const promptSlideAnim = useRef(new Animated.Value(0)).current;

  useEffect(() => {
    if (needsDailyWakeTime) {
      setShowingPrompt(true);
    }
  }, [needsDailyWakeTime]);

  useEffect(() => {
    if (!needsDailyWakeTime && !showingPrompt) {
      if (justDismissedPrompt) {
        mainFadeAnim.setValue(0);
        mainSlideAnim.setValue(40);
        mainScaleAnim.setValue(0.96);
        Animated.parallel([
          Animated.timing(mainFadeAnim, {
            toValue: 1,
            duration: 700,
            useNativeDriver: true,
          }),
          Animated.spring(mainSlideAnim, {
            toValue: 0,
            tension: 50,
            friction: 9,
            useNativeDriver: true,
          }),
          Animated.spring(mainScaleAnim, {
            toValue: 1,
            tension: 50,
            friction: 9,
            useNativeDriver: true,
          }),
        ]).start(() => {
          setJustDismissedPrompt(false);
        });
      } else {
        Animated.timing(fadeAnim, {
          toValue: 1,
          duration: 800,
          useNativeDriver: true,
        }).start();
      }
    }
  }, [needsDailyWakeTime, showingPrompt, justDismissedPrompt, fadeAnim, mainFadeAnim, mainSlideAnim, mainScaleAnim]);

  const handlePromptConfirm = useCallback((wakeH: number, wakeM: number, bedH: number, bedM: number) => {
    Animated.parallel([
      Animated.timing(promptExitAnim, {
        toValue: 0,
        duration: 400,
        useNativeDriver: true,
      }),
      Animated.timing(promptSlideAnim, {
        toValue: -30,
        duration: 400,
        useNativeDriver: true,
      }),
    ]).start(() => {
      confirmDailyWakeTime(wakeH, wakeM, bedH, bedM);
      setShowingPrompt(false);
      setJustDismissedPrompt(true);
      promptExitAnim.setValue(1);
      promptSlideAnim.setValue(0);
    });
  }, [confirmDailyWakeTime, promptExitAnim, promptSlideAnim]);

  useEffect(() => {
    const interval = setInterval(() => setNow(new Date()), 1000);
    return () => clearInterval(interval);
  }, []);

  const canDrinkCoffee = now >= caffeineTimeDate;
  const msUntilCoffee = caffeineTimeDate.getTime() - now.getTime();
  const countdown = formatCountdown(msUntilCoffee);

  const minutesSinceWake = (now.getTime() - wakeTimeDate.getTime()) / 60000;
  const cortisolLevel = getCortisolLevel(Math.max(0, minutesSinceWake));
  const cortisolPercent = Math.round(cortisolLevel * 100);
  const caffeineMinutes = (caffeineTimeDate.getTime() - wakeTimeDate.getTime()) / 60000;
  const cortisolColor = getCaffeineColor(minutesSinceWake, caffeineMinutes);

  const graphWidth = Math.min(width - 40, 400);
  const graphHeight = 180;

  const handleSettingsPress = useCallback(() => {
    if (Platform.OS !== 'web') {
      Haptics.impactAsync(Haptics.ImpactFeedbackStyle.Light);
    }
    router.push('/settings' as never);
  }, [router]);

  if (isLoading) {
    return (
      <View style={[styles.container, { paddingTop: insets.top }]}>
        <StatusBar barStyle="light-content" />
      </View>
    );
  }

  if (showingPrompt || needsDailyWakeTime) {
    return (
      <Animated.View style={{ flex: 1, opacity: promptExitAnim, transform: [{ translateY: promptSlideAnim }] }}>
        <WakeTimePrompt
          onConfirm={handlePromptConfirm}
          defaultWakeHour={wakeHour}
          defaultWakeMinute={wakeMinute}
          defaultBedHour={bedtimeHour}
          defaultBedMinute={bedtimeMinute}
        />
      </Animated.View>
    );
  }

  return (
    <View style={[styles.container, { paddingTop: insets.top }]}>
      <StatusBar barStyle="light-content" />

      <Animated.View style={[styles.content, {
        opacity: justDismissedPrompt ? mainFadeAnim : fadeAnim,
        transform: justDismissedPrompt ? [
          { translateY: mainSlideAnim },
          { scale: mainScaleAnim },
        ] : [],
      }]}>
        <View style={styles.header}>
          <Pressable
            onPress={handleSettingsPress}
            style={({ pressed }) => [styles.headerLeft, pressed && styles.headerLeftPressed]}
            testID="wake-time-label"
          >
            <Sun size={16} color={Colors.accent} />
            <Text style={styles.wakeLabel}>Woke at {formatTime(wakeTimeDate)}</Text>
          </Pressable>
          <Pressable
            onPress={handleSettingsPress}
            style={({ pressed }) => [styles.settingsBtn, pressed && styles.settingsBtnPressed]}
            testID="settings-button"
          >
            <Settings size={20} color={Colors.textSecondary} />
          </Pressable>
        </View>

        <View style={styles.cortisolHeader}>
          <Text style={[styles.cortisolValue, { color: cortisolColor }]}>{cortisolPercent}%</Text>
          <Text style={styles.cortisolLabel}>cortisol level</Text>
        </View>

        <View style={styles.graphCard}>
          <CortisolGraph
            wakeTime={wakeTimeDate}
            caffeineTime={caffeineTimeDate}
            width={graphWidth}
            height={graphHeight}
          />
        </View>

        <View style={styles.legendRow}>
          <View style={styles.legendItem}>
            <View style={styles.legendNowDot}>
              <View style={styles.legendNowDotInner} />
            </View>
            <Text style={styles.legendText}>Now</Text>
          </View>
          <View style={styles.legendItem}>
            <View style={styles.legendGreenLine} />
            <Text style={styles.legendText}>Caffeine OK zone</Text>
          </View>
          <View style={styles.legendItem}>
            <View style={[styles.legendLine, { backgroundColor: Colors.accent }]} />
            <Text style={styles.legendText}>Cortisol</Text>
          </View>
        </View>

        <View style={styles.statusSection}>
          {canDrinkCoffee ? (
            <View style={styles.statusCard}>
              <View style={styles.statusIconContainer}>
                <Coffee size={26} color={Colors.coffeeGreen} />
              </View>
              <View style={styles.statusTextBlock}>
                <Text style={styles.statusTitle}>You're clear for caffeine</Text>
                <Text style={styles.statusSubtitle}>
                  Cortisol has settled — enjoy your coffee
                </Text>
              </View>
            </View>
          ) : (
            <View style={styles.statusCard}>
              <View style={[styles.statusIconContainer, styles.statusIconWait]}>
                <Clock size={26} color={Colors.accent} />
              </View>
              <View style={styles.statusTextBlock}>
                <Text style={styles.statusTitleWait}>Hold off on caffeine</Text>
                <View style={styles.countdownRow}>
                  <Text style={styles.countdownNumber}>{countdown.hours}</Text>
                  <Text style={styles.countdownSep}>:</Text>
                  <Text style={styles.countdownNumber}>{countdown.minutes}</Text>
                  <Text style={styles.countdownSep}>:</Text>
                  <Text style={styles.countdownNumber}>{countdown.seconds}</Text>
                </View>
                <Text style={styles.statusSubtitleWait}>
                  Safe at {formatTime(caffeineTimeDate)}
                </Text>
              </View>
            </View>
          )}
        </View>
      </Animated.View>
    </View>
  );
}

const styles = StyleSheet.create({
  container: {
    flex: 1,
    backgroundColor: Colors.bg,
  },
  content: {
    flex: 1,
    alignItems: 'center',
    paddingHorizontal: 20,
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
  wakeLabel: {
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
  cortisolHeader: {
    alignItems: 'center',
    marginTop: 8,
    marginBottom: 16,
  },
  cortisolValue: {
    fontSize: 52,
    fontWeight: '200' as const,
    color: Colors.textPrimary,
    letterSpacing: -2,
  },
  cortisolLabel: {
    fontSize: 12,
    color: Colors.textMuted,
    fontWeight: '500' as const,
    textTransform: 'uppercase' as const,
    letterSpacing: 2,
    marginTop: -4,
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
  legendNowDot: {
    width: 9,
    height: 9,
    borderRadius: 5,
    backgroundColor: 'rgba(245, 166, 35, 0.2)',
    alignItems: 'center' as const,
    justifyContent: 'center' as const,
  },
  legendNowDotInner: {
    width: 5,
    height: 5,
    borderRadius: 3,
    backgroundColor: '#FFFFFF',
  },
  legendGreenLine: {
    width: 14,
    height: 2.5,
    borderRadius: 2,
    backgroundColor: Colors.coffeeGreen,
    opacity: 0.6,
  },
  legendLine: {
    width: 14,
    height: 2.5,
    borderRadius: 2,
  },
  legendText: {
    fontSize: 11,
    color: Colors.textMuted,
    fontWeight: '500' as const,
  },
  statusSection: {
    width: '100%',
    marginTop: 20,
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
  statusIconContainer: {
    width: 52,
    height: 52,
    borderRadius: 26,
    backgroundColor: 'rgba(34, 197, 94, 0.12)',
    alignItems: 'center',
    justifyContent: 'center',
  },
  statusIconWait: {
    backgroundColor: 'rgba(245, 166, 35, 0.12)',
  },
  statusTextBlock: {
    flex: 1,
  },
  statusTitle: {
    fontSize: 17,
    fontWeight: '600' as const,
    color: Colors.coffeeGreen,
    marginBottom: 2,
  },
  statusTitleWait: {
    fontSize: 17,
    fontWeight: '600' as const,
    color: Colors.accent,
    marginBottom: 6,
  },
  statusSubtitle: {
    fontSize: 13,
    color: Colors.textSecondary,
  },
  statusSubtitleWait: {
    fontSize: 12,
    color: Colors.textMuted,
    marginTop: 4,
  },
  countdownRow: {
    flexDirection: 'row',
    alignItems: 'baseline',
  },
  countdownNumber: {
    fontSize: 28,
    fontWeight: '200' as const,
    color: Colors.textPrimary,
    fontVariant: ['tabular-nums'],
  },
  countdownSep: {
    fontSize: 22,
    fontWeight: '200' as const,
    color: Colors.textMuted,
    marginHorizontal: 2,
  },
});
