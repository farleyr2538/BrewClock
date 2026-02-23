import React, { useMemo, useEffect, useRef, useState, useCallback } from 'react';
import { View, Text, StyleSheet, Animated, PanResponder, Platform } from 'react-native';
import * as Haptics from 'expo-haptics';
import Svg, {
  Path,
  Circle,
  Defs,
  LinearGradient,
  Stop,
  Line,
  Rect,
  Text as SvgText,
} from 'react-native-svg';
import Colors from '@/constants/colors';

interface CortisolGraphProps {
  wakeTime: Date;
  caffeineTime: Date;
  width: number;
  height: number;
}

const GRAPH_PADDING_LEFT = 12;
const GRAPH_PADDING_RIGHT = 24;
const GRAPH_PADDING_TOP = 24;
const GRAPH_PADDING_BOTTOM = 36;
const BUFFER_MINUTES = 15;

export function getCortisolLevel(minutesSinceWake: number): number {
  if (minutesSinceWake < 0) return 0.35;
  if (minutesSinceWake <= 30) {
    const t = minutesSinceWake / 30;
    return 0.35 + 0.65 * Math.sin(t * Math.PI * 0.5);
  }
  if (minutesSinceWake <= 60) {
    const t = (minutesSinceWake - 30) / 30;
    return 1.0 - 0.15 * t;
  }
  if (minutesSinceWake <= 120) {
    const t = (minutesSinceWake - 60) / 60;
    return 0.85 - 0.35 * Math.pow(t, 0.8);
  }
  if (minutesSinceWake <= 240) {
    const t = (minutesSinceWake - 120) / 120;
    return 0.50 - 0.22 * Math.pow(t, 0.7);
  }
  if (minutesSinceWake <= 480) {
    const t = (minutesSinceWake - 240) / 240;
    return 0.28 - 0.12 * t;
  }
  if (minutesSinceWake <= 720) {
    const t = (minutesSinceWake - 480) / 240;
    return 0.16 - 0.06 * t;
  }
  return 0.10;
}

export function getCaffeineColor(minutesSinceWake: number, caffeineMinutes: number): string {
  if (minutesSinceWake >= caffeineMinutes) return Colors.coffeeGreen;
  const ratio = minutesSinceWake / caffeineMinutes;
  if (ratio >= 0.8) return '#F59E0B';
  if (ratio >= 0.5) return Colors.cortisolMid;
  return '#EF4444';
}

function buildSmoothPath(points: { x: number; y: number }[]): string {
  if (points.length < 2) return '';
  let d = `M ${points[0].x} ${points[0].y}`;
  for (let i = 0; i < points.length - 1; i++) {
    const p0 = points[Math.max(0, i - 1)];
    const p1 = points[i];
    const p2 = points[i + 1];
    const p3 = points[Math.min(points.length - 1, i + 2)];
    const tension = 0.3;
    const cp1x = p1.x + (p2.x - p0.x) * tension;
    const cp1y = p1.y + (p2.y - p0.y) * tension;
    const cp2x = p2.x - (p3.x - p1.x) * tension;
    const cp2y = p2.y - (p3.y - p1.y) * tension;
    d += ` C ${cp1x} ${cp1y}, ${cp2x} ${cp2y}, ${p2.x} ${p2.y}`;
  }
  return d;
}

const MAX_LABELS = 6;

function generateTimeLabels(startMinutes: number, endMinutes: number): { minutes: number; label: string }[] {
  const range = endMinutes - startMinutes;
  const labels: { minutes: number; label: string }[] = [];

  if (startMinutes <= 0) {
    labels.push({ minutes: 0, label: 'Wake' });
  }

  let step: number;
  if (range <= 120) step = 30;
  else if (range <= 240) step = 60;
  else if (range <= 720) step = 120;
  else if (range <= 1440) step = 240;
  else step = 480;

  while (Math.floor((endMinutes - Math.max(startMinutes, step)) / step) + 1 > MAX_LABELS) {
    step *= 2;
  }

  const firstTick = Math.ceil(Math.max(startMinutes, step) / step) * step;
  for (let m = firstTick; m <= endMinutes; m += step) {
    if (m === 0) continue;
    labels.push({ minutes: m, label: formatMinuteLabel(m) });
  }

  return labels;
}

function formatMinuteLabel(m: number): string {
  if (m < 0) {
    return `-${Math.abs(m)}m`;
  }
  if (m < 60) return `+${m}m`;
  const hours = Math.floor(m / 60);
  const mins = m % 60;
  if (mins === 0) return `+${hours}h`;
  return `+${hours}:${mins.toString().padStart(2, '0')}`;
}

export default React.memo(function CortisolGraph({
  wakeTime,
  caffeineTime,
  width,
  height,
}: CortisolGraphProps) {
  const pulseAnim = useRef(new Animated.Value(0)).current;
  const now = new Date();
  const minutesSinceWake = (now.getTime() - wakeTime.getTime()) / 60000;
  const caffeineMinutes = (caffeineTime.getTime() - wakeTime.getTime()) / 60000;

  const [tooltip, setTooltip] = useState<{ x: number; y: number; minutes: number; level: number } | null>(null);
  const tooltipOpacity = useRef(new Animated.Value(0)).current;
  const lastHapticMinutes = useRef<number | null>(null);

  const endMinutes = Math.max(0, minutesSinceWake) + BUFFER_MINUTES;
  const startMinutes = Math.min(0, minutesSinceWake - 10);
  const maxMinutes = Math.max(endMinutes, caffeineMinutes + 10, 60);
  const minMinutes = startMinutes;

  useEffect(() => {
    const pulse = Animated.loop(
      Animated.sequence([
        Animated.timing(pulseAnim, { toValue: 1, duration: 2000, useNativeDriver: true }),
        Animated.timing(pulseAnim, { toValue: 0, duration: 2000, useNativeDriver: true }),
      ])
    );
    pulse.start();
    return () => pulse.stop();
  }, [pulseAnim]);

  const graphW = width - GRAPH_PADDING_LEFT - GRAPH_PADDING_RIGHT;
  const graphH = height - GRAPH_PADDING_TOP - GRAPH_PADDING_BOTTOM;
  const range = maxMinutes - minMinutes;

  const minutesToX = useCallback((minutes: number) => {
    return ((minutes - minMinutes) / range) * graphW;
  }, [minMinutes, range, graphW]);

  const xToMinutes = useCallback((x: number) => {
    return ((x - GRAPH_PADDING_LEFT) / graphW) * range + minMinutes;
  }, [minMinutes, range, graphW]);

  const caffeineLevel = getCortisolLevel(caffeineMinutes);
  const caffeineY = GRAPH_PADDING_TOP + graphH * (1 - caffeineLevel);

  const curvePoints = useMemo(() => {
    const pts: { x: number; y: number }[] = [];
    const steps = 100;
    for (let i = 0; i <= steps; i++) {
      const minutes = minMinutes + (i / steps) * range;
      const level = getCortisolLevel(minutes);
      const x = GRAPH_PADDING_LEFT + minutesToX(minutes);
      const y = GRAPH_PADDING_TOP + graphH * (1 - level);
      pts.push({ x, y });
    }
    return pts;
  }, [graphW, graphH, range, minMinutes, minutesToX]);

  const linePath = useMemo(() => buildSmoothPath(curvePoints), [curvePoints]);

  const greenZoneFillPath = useMemo(() => {
    if (!linePath) return '';
    const bottomY = GRAPH_PADDING_TOP + graphH;
    const greenPts: { x: number; y: number }[] = [];
    const steps = 200;

    let crossX: number | null = null;
    let prevY: number | null = null;
    let prevX: number | null = null;

    for (let i = 0; i <= steps; i++) {
      const minutes = minMinutes + (i / steps) * range;
      const level = getCortisolLevel(minutes);
      const y = GRAPH_PADDING_TOP + graphH * (1 - level);
      const x = GRAPH_PADDING_LEFT + minutesToX(minutes);

      if (prevY !== null && prevX !== null && crossX === null) {
        if (prevY < caffeineY && y >= caffeineY) {
          const t = (caffeineY - prevY) / (y - prevY);
          crossX = prevX + t * (x - prevX);
          greenPts.push({ x: crossX, y: caffeineY });
        }
      }

      if (y >= caffeineY) {
        greenPts.push({ x, y: Math.min(y, bottomY) });
      }

      prevY = y;
      prevX = x;
    }
    if (greenPts.length < 2) return '';

    const smoothTop = buildSmoothPath(greenPts);
    const firstX = greenPts[0].x;
    const lastX = greenPts[greenPts.length - 1].x;
    return `${smoothTop} L ${lastX} ${bottomY} L ${firstX} ${bottomY} Z`;
  }, [graphH, range, minMinutes, minutesToX, caffeineY, linePath]);

  const fillPath = useMemo(() => {
    if (!linePath) return '';
    const bottomY = GRAPH_PADDING_TOP + graphH;
    const firstX = curvePoints[0]?.x ?? GRAPH_PADDING_LEFT;
    const lastX = curvePoints[curvePoints.length - 1]?.x ?? (GRAPH_PADDING_LEFT + graphW);
    return `${linePath} L ${lastX} ${bottomY} L ${firstX} ${bottomY} Z`;
  }, [linePath, graphH, graphW, curvePoints]);

  const clampedNow = Math.max(minMinutes, Math.min(minutesSinceWake, maxMinutes));
  const currentX = GRAPH_PADDING_LEFT + minutesToX(clampedNow);
  const currentLevel = getCortisolLevel(Math.max(0, minutesSinceWake));
  const currentY = GRAPH_PADDING_TOP + graphH * (1 - currentLevel);

  const timeLabels = useMemo(() => generateTimeLabels(minMinutes, maxMinutes), [minMinutes, maxMinutes]);

  const labelPositions = useMemo(() => {
    return timeLabels.map((tl) => ({
      x: GRAPH_PADDING_LEFT + minutesToX(tl.minutes),
      label: tl.label,
      minutes: tl.minutes,
    }));
  }, [timeLabels, minutesToX]);

  const gridLines = useMemo(() => {
    return [0.25, 0.5, 0.75].map((level) => ({
      y: GRAPH_PADDING_TOP + graphH * (1 - level),
      level,
    }));
  }, [graphH]);

  const bottomY = GRAPH_PADDING_TOP + graphH;

  const showTooltip = useCallback((touchX: number) => {
    const mins = xToMinutes(touchX);
    const clampedMins = Math.max(minMinutes, Math.min(mins, maxMinutes));
    const level = getCortisolLevel(clampedMins);
    const x = GRAPH_PADDING_LEFT + minutesToX(clampedMins);
    const y = GRAPH_PADDING_TOP + graphH * (1 - level);

    const roundedMins = Math.round(clampedMins);
    if (lastHapticMinutes.current === null || Math.abs(roundedMins - lastHapticMinutes.current) >= 5) {
      lastHapticMinutes.current = roundedMins;
      if (Platform.OS !== 'web') {
        Haptics.selectionAsync();
      }
    }

    setTooltip({ x, y, minutes: clampedMins, level });
    Animated.timing(tooltipOpacity, {
      toValue: 1,
      duration: 100,
      useNativeDriver: true,
    }).start();
  }, [xToMinutes, minutesToX, graphH, minMinutes, maxMinutes, tooltipOpacity]);

  const hideTooltip = useCallback(() => {
    lastHapticMinutes.current = null;
    Animated.timing(tooltipOpacity, {
      toValue: 0,
      duration: 200,
      useNativeDriver: true,
    }).start(() => setTooltip(null));
  }, [tooltipOpacity]);

  const panResponder = useMemo(() => PanResponder.create({
    onStartShouldSetPanResponder: () => true,
    onMoveShouldSetPanResponder: () => true,
    onPanResponderGrant: (evt) => {
      const touchX = evt.nativeEvent.locationX;
      showTooltip(touchX);
    },
    onPanResponderMove: (evt) => {
      const touchX = evt.nativeEvent.locationX;
      showTooltip(touchX);
    },
    onPanResponderRelease: () => {
      hideTooltip();
    },
    onPanResponderTerminate: () => {
      hideTooltip();
    },
  }), [showTooltip, hideTooltip]);

  const tooltipColor = tooltip
    ? getCaffeineColor(tooltip.minutes, caffeineMinutes)
    : Colors.textPrimary;

  const tooltipLevelPercent = tooltip ? Math.round(tooltip.level * 100) : 0;

  const tooltipTimeLabel = useMemo(() => {
    if (!tooltip) return '';
    const mins = tooltip.minutes;
    if (mins < 0) return `${Math.round(Math.abs(mins))}m before wake`;
    if (mins < 60) return `+${Math.round(mins)}m`;
    const h = Math.floor(mins / 60);
    const m = Math.round(mins % 60);
    return `+${h}h ${m}m`;
  }, [tooltip]);

  const caffeineThresholdLabel = `${Math.round(caffeineLevel * 100)}%`;

  return (
    <View style={[styles.container, { width, height: height + 20 }]} {...panResponder.panHandlers}>
      <Svg width={width} height={height} viewBox={`0 0 ${width} ${height}`}>
        <Defs>
          <LinearGradient id="cortisolFill" x1="0" y1="0" x2="0" y2="1">
            <Stop offset="0" stopColor={Colors.accent} stopOpacity="0.15" />
            <Stop offset="0.5" stopColor={Colors.accent} stopOpacity="0.05" />
            <Stop offset="1" stopColor={Colors.accent} stopOpacity="0" />
          </LinearGradient>
          <LinearGradient id="greenZoneFill" x1="0" y1="0" x2="0" y2="1">
            <Stop offset="0" stopColor={Colors.coffeeGreen} stopOpacity="0.12" />
            <Stop offset="1" stopColor={Colors.coffeeGreen} stopOpacity="0.04" />
          </LinearGradient>
          <LinearGradient id="lineGrad" x1="0" y1="0" x2="1" y2="0">
            <Stop offset="0" stopColor={Colors.accentWarm} stopOpacity="1" />
            <Stop offset="0.25" stopColor={Colors.accent} stopOpacity="1" />
            <Stop offset="0.6" stopColor={Colors.accentCool} stopOpacity="0.7" />
            <Stop offset="1" stopColor={Colors.accentCool} stopOpacity="0.3" />
          </LinearGradient>
        </Defs>

        {gridLines.map((g, idx) => (
          <Line
            key={`grid-${idx}`}
            x1={GRAPH_PADDING_LEFT}
            y1={g.y}
            x2={GRAPH_PADDING_LEFT + graphW}
            y2={g.y}
            stroke={Colors.surface}
            strokeWidth={1}
            strokeDasharray="4,6"
          />
        ))}

        <Line
          x1={GRAPH_PADDING_LEFT}
          y1={bottomY}
          x2={GRAPH_PADDING_LEFT + graphW}
          y2={bottomY}
          stroke={Colors.surface}
          strokeWidth={1}
        />

        {labelPositions.map((lp, idx) => (
          <Line
            key={`tick-${idx}`}
            x1={lp.x}
            y1={bottomY}
            x2={lp.x}
            y2={bottomY + 4}
            stroke={Colors.textMuted}
            strokeWidth={1}
          />
        ))}

        <Line
          x1={GRAPH_PADDING_LEFT}
          y1={caffeineY}
          x2={GRAPH_PADDING_LEFT + graphW}
          y2={caffeineY}
          stroke={Colors.coffeeGreen}
          strokeWidth={1}
          strokeDasharray="4,4"
          opacity={0.45}
        />

        <SvgText
          x={GRAPH_PADDING_LEFT + graphW + 4}
          y={caffeineY + 3.5}
          fill={Colors.coffeeGreen}
          fontSize={8}
          fontWeight="600"
          opacity={0.7}
        >
          {caffeineThresholdLabel}
        </SvgText>

        {greenZoneFillPath ? (
          <Path
            d={greenZoneFillPath}
            fill="url(#greenZoneFill)"
          />
        ) : null}

        <Path
          d={fillPath}
          fill="url(#cortisolFill)"
        />

        <Path
          d={linePath}
          stroke="url(#lineGrad)"
          strokeWidth={2.5}
          fill="none"
          strokeLinecap="round"
          strokeLinejoin="round"
        />

        {minutesSinceWake >= minMinutes && minutesSinceWake <= maxMinutes && (
          <>
            <Line
              x1={currentX}
              y1={currentY}
              x2={currentX}
              y2={bottomY}
              stroke={Colors.textPrimary}
              strokeWidth={1}
              strokeDasharray="2,3"
              opacity={0.25}
            />
            <Circle
              cx={currentX}
              cy={currentY}
              r={7}
              fill={Colors.accent}
              opacity={0.15}
            />
            <Circle
              cx={currentX}
              cy={currentY}
              r={4}
              fill="#FFFFFF"
            />
            <Circle
              cx={currentX}
              cy={currentY}
              r={2}
              fill={Colors.accent}
            />
          </>
        )}

        {tooltip && (
          <>
            <Line
              x1={tooltip.x}
              y1={GRAPH_PADDING_TOP}
              x2={tooltip.x}
              y2={bottomY}
              stroke={tooltipColor}
              strokeWidth={1}
              opacity={0.4}
            />
            <Circle
              cx={tooltip.x}
              cy={tooltip.y}
              r={6}
              fill={tooltipColor}
              opacity={0.25}
            />
            <Circle
              cx={tooltip.x}
              cy={tooltip.y}
              r={3.5}
              fill={tooltipColor}
            />
          </>
        )}
      </Svg>

      <View style={[styles.labelsRow, { width, paddingLeft: GRAPH_PADDING_LEFT, paddingRight: GRAPH_PADDING_RIGHT }]}>
        {labelPositions.map((lp, idx) => (
          <Text
            key={`label-${idx}`}
            style={[
              styles.timeLabel,
              {
                position: 'absolute' as const,
                left: lp.x - 20,
                width: 40,
              },
              idx === 0 && { left: lp.x - 4, width: 40, textAlign: 'left' as const },
            ]}
          >
            {lp.label}
          </Text>
        ))}

        {minutesSinceWake >= minMinutes && minutesSinceWake <= maxMinutes && (
          <Text
            style={[
              styles.nowLabel,
              {
                position: 'absolute' as const,
                left: currentX - 14,
                width: 28,
              },
            ]}
          >
            Now
          </Text>
        )}
      </View>

      {tooltip && (
        <Animated.View
          style={[
            styles.tooltipContainer,
            {
              opacity: tooltipOpacity,
              left: Math.max(8, Math.min(tooltip.x - 44, width - 96)),
              top: Math.max(0, tooltip.y - 52),
            },
          ]}
          pointerEvents="none"
        >
          <View style={[styles.tooltipBubble, { borderColor: tooltipColor }]}>
            <Text style={[styles.tooltipLevel, { color: tooltipColor }]}>{tooltipLevelPercent}%</Text>
            <Text style={styles.tooltipTime}>{tooltipTimeLabel}</Text>
          </View>
        </Animated.View>
      )}
    </View>
  );
});

const styles = StyleSheet.create({
  container: {
    position: 'relative' as const,
  },
  labelsRow: {
    position: 'relative' as const,
    height: 20,
    marginTop: -2,
  },
  timeLabel: {
    fontSize: 10,
    color: Colors.textMuted,
    textAlign: 'center' as const,
    fontWeight: '500' as const,
  },
  nowLabel: {
    fontSize: 9,
    color: Colors.textPrimary,
    textAlign: 'center' as const,
    fontWeight: '600' as const,
    top: -2,
  },
  tooltipContainer: {
    position: 'absolute' as const,
    zIndex: 10,
    alignItems: 'center',
  },
  tooltipBubble: {
    backgroundColor: Colors.bgCard,
    borderRadius: 10,
    paddingHorizontal: 10,
    paddingVertical: 5,
    borderWidth: 1.5,
    alignItems: 'center',
    minWidth: 64,
  },
  tooltipLevel: {
    fontSize: 15,
    fontWeight: '700' as const,
  },
  tooltipTime: {
    fontSize: 9,
    color: Colors.textMuted,
    fontWeight: '500' as const,
    marginTop: 1,
  },
});
