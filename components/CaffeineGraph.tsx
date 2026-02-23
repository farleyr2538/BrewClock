import React, { useMemo, useRef, useState, useCallback, useEffect } from 'react';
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

interface CaffeineGraphProps {
  bedtime: Date;
  width: number;
  height: number;
  caffeineMg?: number;
  clearanceHours?: number;
}

const GRAPH_PADDING_LEFT = 12;
const GRAPH_PADDING_RIGHT = 24;
const GRAPH_PADDING_TOP = 24;
const GRAPH_PADDING_BOTTOM = 36;

const CAFFEINE_HALF_LIFE_HOURS = 5.5;
const DEFAULT_CAFFEINE_MG = 95;
const SLEEP_THRESHOLD_MG = 25;

export function getCaffeineLevel(hoursAfterDrink: number, initialMg: number = DEFAULT_CAFFEINE_MG): number {
  if (hoursAfterDrink < 0) return 0;
  return initialMg * Math.pow(0.5, hoursAfterDrink / CAFFEINE_HALF_LIFE_HOURS);
}

export function getHoursToThreshold(initialMg: number = DEFAULT_CAFFEINE_MG): number {
  return CAFFEINE_HALF_LIFE_HOURS * Math.log2(initialMg / SLEEP_THRESHOLD_MG);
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

function formatHourLabel(hours: number): string {
  if (hours === 0) return 'Now';
  if (hours < 1) return `+${Math.round(hours * 60)}m`;
  const h = Math.floor(hours);
  const m = Math.round((hours - h) * 60);
  if (m === 0) return `+${h}h`;
  return `+${h}:${m.toString().padStart(2, '0')}`;
}

function formatTimeOfDay(date: Date): string {
  const h = date.getHours();
  const m = date.getMinutes();
  const ampm = h >= 12 ? 'PM' : 'AM';
  const dh = h % 12 || 12;
  return `${dh}:${m.toString().padStart(2, '0')} ${ampm}`;
}

export default React.memo(function CaffeineGraph({
  bedtime,
  width,
  height,
  caffeineMg = DEFAULT_CAFFEINE_MG,
  clearanceHours,
}: CaffeineGraphProps) {
  const now = new Date();
  const hoursToBed = Math.max(0, (bedtime.getTime() - now.getTime()) / 3600000);
  const hoursToThreshold = clearanceHours ?? getHoursToThreshold(caffeineMg);
  const maxHours = Math.max(hoursToBed + 1.5, hoursToThreshold + 1, 8);
  const initialMg = caffeineMg;

  const [tooltip, setTooltip] = useState<{ x: number; y: number; hours: number; mg: number } | null>(null);
  const tooltipOpacity = useRef(new Animated.Value(0)).current;
  const lastHapticHour = useRef<number | null>(null);

  const graphW = width - GRAPH_PADDING_LEFT - GRAPH_PADDING_RIGHT;
  const graphH = height - GRAPH_PADDING_TOP - GRAPH_PADDING_BOTTOM;

  const maxMg = initialMg + 10;

  const hoursToX = useCallback((hours: number) => {
    return (hours / maxHours) * graphW;
  }, [maxHours, graphW]);

  const xToHours = useCallback((x: number) => {
    return ((x - GRAPH_PADDING_LEFT) / graphW) * maxHours;
  }, [maxHours, graphW]);

  const mgToY = useCallback((mg: number) => {
    return GRAPH_PADDING_TOP + graphH * (1 - mg / maxMg);
  }, [graphH, maxMg]);

  const thresholdY = mgToY(SLEEP_THRESHOLD_MG);
  const bedtimeX = GRAPH_PADDING_LEFT + hoursToX(hoursToBed);

  const caffeineAtBedtime = getCaffeineLevel(hoursToBed);
  const canDrinkNow = caffeineAtBedtime <= SLEEP_THRESHOLD_MG;

  const curvePoints = useMemo(() => {
    const pts: { x: number; y: number }[] = [];
    const steps = 100;
    for (let i = 0; i <= steps; i++) {
      const hours = (i / steps) * maxHours;
      const mg = getCaffeineLevel(hours, initialMg);
      const x = GRAPH_PADDING_LEFT + hoursToX(hours);
      const y = mgToY(mg);
      pts.push({ x, y });
    }
    return pts;
  }, [maxHours, hoursToX, mgToY]);

  const linePath = useMemo(() => buildSmoothPath(curvePoints), [curvePoints]);

  const fillPath = useMemo(() => {
    if (!linePath) return '';
    const bottomY = GRAPH_PADDING_TOP + graphH;
    const firstX = curvePoints[0]?.x ?? GRAPH_PADDING_LEFT;
    const lastX = curvePoints[curvePoints.length - 1]?.x ?? (GRAPH_PADDING_LEFT + graphW);
    return `${linePath} L ${lastX} ${bottomY} L ${firstX} ${bottomY} Z`;
  }, [linePath, graphH, graphW, curvePoints]);

  const safeFillPath = useMemo(() => {
    if (!linePath) return '';
    const bottomY = GRAPH_PADDING_TOP + graphH;
    const safePts: { x: number; y: number }[] = [];

    let crossX: number | null = null;
    let prevY: number | null = null;
    let prevX: number | null = null;

    const steps = 200;
    for (let i = 0; i <= steps; i++) {
      const hours = (i / steps) * maxHours;
      const mg = getCaffeineLevel(hours, initialMg);
      const y = mgToY(mg);
      const x = GRAPH_PADDING_LEFT + hoursToX(hours);

      if (prevY !== null && prevX !== null && crossX === null) {
        if (prevY < thresholdY && y >= thresholdY) {
          const t = (thresholdY - prevY) / (y - prevY);
          crossX = prevX + t * (x - prevX);
          safePts.push({ x: crossX, y: thresholdY });
        }
      }

      if (y >= thresholdY) {
        safePts.push({ x, y: Math.min(y, bottomY) });
      }

      prevY = y;
      prevX = x;
    }

    if (safePts.length < 2) return '';
    const smoothTop = buildSmoothPath(safePts);
    const firstX = safePts[0].x;
    const lastX = safePts[safePts.length - 1].x;
    return `${smoothTop} L ${lastX} ${bottomY} L ${firstX} ${bottomY} Z`;
  }, [maxHours, hoursToX, mgToY, thresholdY, graphH, linePath]);

  const timeLabels = useMemo(() => {
    const labels: { hours: number; label: string }[] = [];
    labels.push({ hours: 0, label: 'Now' });
    const range = maxHours;
    let step: number;
    if (range <= 4) step = 1;
    else if (range <= 8) step = 2;
    else step = 3;
    for (let h = step; h <= maxHours; h += step) {
      labels.push({ hours: h, label: formatHourLabel(h) });
    }
    return labels;
  }, [maxHours]);

  const labelPositions = useMemo(() => {
    return timeLabels.map((tl) => ({
      x: GRAPH_PADDING_LEFT + hoursToX(tl.hours),
      label: tl.label,
    }));
  }, [timeLabels, hoursToX]);

  const gridLines = useMemo(() => {
    const lines: { y: number; label: string }[] = [];
    const mgSteps = [25, 50, 75];
    for (const mg of mgSteps) {
      if (mg < maxMg) {
        lines.push({ y: mgToY(mg), label: `${mg}mg` });
      }
    }
    return lines;
  }, [mgToY, maxMg]);

  const bottomY = GRAPH_PADDING_TOP + graphH;

  const showTooltip = useCallback((touchX: number) => {
    const hrs = xToHours(touchX);
    const clampedHrs = Math.max(0, Math.min(hrs, maxHours));
    const mg = getCaffeineLevel(clampedHrs, initialMg);
    const x = GRAPH_PADDING_LEFT + hoursToX(clampedHrs);
    const y = mgToY(mg);

    const roundedHrs = Math.round(clampedHrs * 4) / 4;
    if (lastHapticHour.current === null || Math.abs(roundedHrs - lastHapticHour.current) >= 0.25) {
      lastHapticHour.current = roundedHrs;
      if (Platform.OS !== 'web') {
        Haptics.selectionAsync();
      }
    }

    setTooltip({ x, y, hours: clampedHrs, mg });
    Animated.timing(tooltipOpacity, {
      toValue: 1,
      duration: 100,
      useNativeDriver: true,
    }).start();
  }, [xToHours, hoursToX, mgToY, maxHours, tooltipOpacity]);

  const hideTooltip = useCallback(() => {
    lastHapticHour.current = null;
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
      showTooltip(evt.nativeEvent.locationX);
    },
    onPanResponderMove: (evt) => {
      showTooltip(evt.nativeEvent.locationX);
    },
    onPanResponderRelease: () => {
      hideTooltip();
    },
    onPanResponderTerminate: () => {
      hideTooltip();
    },
  }), [showTooltip, hideTooltip]);

  const tooltipColor = useMemo(() => {
    if (!tooltip) return Colors.textPrimary;
    if (tooltip.mg <= SLEEP_THRESHOLD_MG) return Colors.coffeeGreen;
    if (tooltip.mg <= 50) return '#F59E0B';
    return Colors.accentWarm;
  }, [tooltip]);

  const tooltipTimeLabel = useMemo(() => {
    if (!tooltip) return '';
    const futureDate = new Date(now.getTime() + tooltip.hours * 3600000);
    return formatTimeOfDay(futureDate);
  }, [tooltip, now]);

  return (
    <View style={[styles.container, { width, height: height + 20 }]} {...panResponder.panHandlers}>
      <Svg width={width} height={height} viewBox={`0 0 ${width} ${height}`}>
        <Defs>
          <LinearGradient id="caffeineFill" x1="0" y1="0" x2="0" y2="1">
            <Stop offset="0" stopColor={Colors.coffeeBrown} stopOpacity="0.15" />
            <Stop offset="0.5" stopColor={Colors.coffeeBrown} stopOpacity="0.05" />
            <Stop offset="1" stopColor={Colors.coffeeBrown} stopOpacity="0" />
          </LinearGradient>
          <LinearGradient id="safeZoneFill" x1="0" y1="0" x2="0" y2="1">
            <Stop offset="0" stopColor={Colors.coffeeGreen} stopOpacity="0.12" />
            <Stop offset="1" stopColor={Colors.coffeeGreen} stopOpacity="0.04" />
          </LinearGradient>
          <LinearGradient id="caffeineLineGrad" x1="0" y1="0" x2="1" y2="0">
            <Stop offset="0" stopColor={Colors.coffeeBrown} stopOpacity="1" />
            <Stop offset="0.5" stopColor={Colors.accent} stopOpacity="0.8" />
            <Stop offset="1" stopColor={Colors.accentCool} stopOpacity="0.4" />
          </LinearGradient>
        </Defs>

        {gridLines.map((g, idx) => (
          <React.Fragment key={`grid-${idx}`}>
            <Line
              x1={GRAPH_PADDING_LEFT}
              y1={g.y}
              x2={GRAPH_PADDING_LEFT + graphW}
              y2={g.y}
              stroke={Colors.surface}
              strokeWidth={1}
              strokeDasharray="4,6"
            />
            <SvgText
              x={GRAPH_PADDING_LEFT + graphW + 4}
              y={g.y + 3}
              fill={Colors.textMuted}
              fontSize={8}
              fontWeight="500"
            >
              {g.label}
            </SvgText>
          </React.Fragment>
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
          y1={thresholdY}
          x2={GRAPH_PADDING_LEFT + graphW}
          y2={thresholdY}
          stroke={Colors.coffeeGreen}
          strokeWidth={1}
          strokeDasharray="4,4"
          opacity={0.45}
        />
        <SvgText
          x={GRAPH_PADDING_LEFT + graphW + 4}
          y={thresholdY + 3.5}
          fill={Colors.coffeeGreen}
          fontSize={8}
          fontWeight="600"
          opacity={0.7}
        >
          {SLEEP_THRESHOLD_MG}mg
        </SvgText>

        {hoursToBed > 0 && hoursToBed <= maxHours && (
          <>
            <Line
              x1={bedtimeX}
              y1={GRAPH_PADDING_TOP}
              x2={bedtimeX}
              y2={bottomY}
              stroke={Colors.accentCool}
              strokeWidth={1.5}
              strokeDasharray="6,4"
              opacity={0.5}
            />
            <SvgText
              x={bedtimeX}
              y={GRAPH_PADDING_TOP - 6}
              fill={Colors.accentCool}
              fontSize={9}
              fontWeight="600"
              textAnchor="middle"
              opacity={0.8}
            >
              Bedtime
            </SvgText>
          </>
        )}

        {safeFillPath ? (
          <Path d={safeFillPath} fill="url(#safeZoneFill)" />
        ) : null}

        <Path d={fillPath} fill="url(#caffeineFill)" />

        <Path
          d={linePath}
          stroke="url(#caffeineLineGrad)"
          strokeWidth={2.5}
          fill="none"
          strokeLinecap="round"
          strokeLinejoin="round"
        />

        <Circle
          cx={GRAPH_PADDING_LEFT + hoursToX(0)}
          cy={mgToY(initialMg)}
          r={5}
          fill={Colors.coffeeBrown}
          opacity={0.3}
        />
        <Circle
          cx={GRAPH_PADDING_LEFT + hoursToX(0)}
          cy={mgToY(initialMg)}
          r={3}
          fill={Colors.coffeeBrown}
        />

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
            <Text style={[styles.tooltipLevel, { color: tooltipColor }]}>{Math.round(tooltip.mg)}mg</Text>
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
