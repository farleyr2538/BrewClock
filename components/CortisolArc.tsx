import React, { useMemo, useEffect, useRef } from 'react';
import { View, StyleSheet, Animated } from 'react-native';
import Svg, { Path, Circle, Defs, LinearGradient, Stop, Text as SvgText } from 'react-native-svg';
import Colors from '@/constants/colors';

interface CortisolArcProps {
  wakeTime: Date;
  caffeineTime: Date;
  size: number;
}

function getCortisolLevel(minutesSinceWake: number): number {
  if (minutesSinceWake < 0) return 0.15;
  if (minutesSinceWake <= 30) {
    return 0.15 + (0.85 * (minutesSinceWake / 30));
  }
  if (minutesSinceWake <= 60) {
    return 1.0 - (0.15 * ((minutesSinceWake - 30) / 30));
  }
  if (minutesSinceWake <= 120) {
    return 0.85 - (0.25 * ((minutesSinceWake - 60) / 60));
  }
  if (minutesSinceWake <= 240) {
    return 0.6 - (0.2 * ((minutesSinceWake - 120) / 120));
  }
  if (minutesSinceWake <= 480) {
    return 0.4 - (0.15 * ((minutesSinceWake - 240) / 240));
  }
  return 0.25;
}

function polarToCartesian(cx: number, cy: number, r: number, angleDeg: number) {
  const angleRad = ((angleDeg - 90) * Math.PI) / 180.0;
  return {
    x: cx + r * Math.cos(angleRad),
    y: cy + r * Math.sin(angleRad),
  };
}

function describeArc(cx: number, cy: number, r: number, startAngle: number, endAngle: number) {
  const start = polarToCartesian(cx, cy, r, endAngle);
  const end = polarToCartesian(cx, cy, r, startAngle);
  const largeArcFlag = endAngle - startAngle <= 180 ? '0' : '1';
  return `M ${start.x} ${start.y} A ${r} ${r} 0 ${largeArcFlag} 0 ${end.x} ${end.y}`;
}

export default React.memo(function CortisolArc({ wakeTime, caffeineTime, size }: CortisolArcProps) {
  const pulseAnim = useRef(new Animated.Value(0.6)).current;

  const now = new Date();
  const minutesSinceWake = (now.getTime() - wakeTime.getTime()) / 60000;
  const canDrinkCoffee = now >= caffeineTime;

  useEffect(() => {
    if (!canDrinkCoffee) {
      const pulse = Animated.loop(
        Animated.sequence([
          Animated.timing(pulseAnim, { toValue: 1, duration: 1500, useNativeDriver: true }),
          Animated.timing(pulseAnim, { toValue: 0.6, duration: 1500, useNativeDriver: true }),
        ])
      );
      pulse.start();
      return () => pulse.stop();
    } else {
      pulseAnim.setValue(1);
    }
  }, [canDrinkCoffee, pulseAnim]);

  const cx = size / 2;
  const cy = size / 2;
  const radius = size * 0.38;
  const startAngle = -120;
  const endAngle = 120;
  const totalAngle = endAngle - startAngle;

  const totalMinutesShown = 360;

  const segments = useMemo(() => {
    const segs: { path: string; color: string }[] = [];
    const numSegments = 60;
    const segAngle = totalAngle / numSegments;

    for (let i = 0; i < numSegments; i++) {
      const segStart = startAngle + i * segAngle;
      const segEnd = segStart + segAngle + 0.5;
      const minutesAtSeg = (i / numSegments) * totalMinutesShown;
      const level = getCortisolLevel(minutesAtSeg);

      let color: string;
      if (level > 0.7) {
        const t = (level - 0.7) / 0.3;
        color = interpolateColor(Colors.cortisolMid, Colors.cortisolHigh, t);
      } else if (level > 0.4) {
        const t = (level - 0.4) / 0.3;
        color = interpolateColor(Colors.cortisolLow, Colors.cortisolMid, t);
      } else {
        const t = level / 0.4;
        color = interpolateColor('#1E3A5F', Colors.cortisolLow, t);
      }

      segs.push({
        path: describeArc(cx, cy, radius, segStart, segEnd),
        color,
      });
    }
    return segs;
  }, [cx, cy, radius, totalMinutesShown]);

  const currentProgress = Math.max(0, Math.min(1, minutesSinceWake / totalMinutesShown));
  const currentAngle = startAngle + currentProgress * totalAngle;
  const currentPos = polarToCartesian(cx, cy, radius, currentAngle);

  const caffeineMinutes = (caffeineTime.getTime() - wakeTime.getTime()) / 60000;
  const caffeineProgress = Math.max(0, Math.min(1, caffeineMinutes / totalMinutesShown));
  const caffeineAngle = startAngle + caffeineProgress * totalAngle;
  const caffeinePos = polarToCartesian(cx, cy, radius, caffeineAngle);

  const timeLabels = useMemo(() => {
    const labels: { x: number; y: number; text: string }[] = [];
    const labelCount = 6;
    for (let i = 0; i <= labelCount; i++) {
      const progress = i / labelCount;
      const angle = startAngle + progress * totalAngle;
      const labelRadius = radius + size * 0.08;
      const pos = polarToCartesian(cx, cy, labelRadius, angle);
      const minutes = progress * totalMinutesShown;
      const hours = Math.floor(minutes / 60);
      const mins = Math.round(minutes % 60);
      const label = hours > 0 ? `${hours}h${mins > 0 ? `${mins}m` : ''}` : `${mins}m`;
      labels.push({ x: pos.x, y: pos.y, text: label });
    }
    return labels;
  }, [cx, cy, radius, size, totalMinutesShown]);

  const bgArcPath = describeArc(cx, cy, radius, startAngle, endAngle);

  const innerRings = useMemo(() => {
    const rings: string[] = [];
    for (let i = 1; i <= 3; i++) {
      const r = radius - i * (size * 0.04);
      if (r > 0) {
        rings.push(describeArc(cx, cy, r, startAngle, endAngle));
      }
    }
    return rings;
  }, [cx, cy, radius, size]);

  return (
    <View style={[styles.container, { width: size, height: size }]}>
      <Animated.View style={{ opacity: pulseAnim }}>
        <Svg width={size} height={size} viewBox={`0 0 ${size} ${size}`}>
          <Defs>
            <LinearGradient id="currentGlow" x1="0" y1="0" x2="1" y2="1">
              <Stop offset="0" stopColor={canDrinkCoffee ? Colors.coffeeGreen : Colors.accent} stopOpacity="0.8" />
              <Stop offset="1" stopColor={canDrinkCoffee ? Colors.coffeeGreen : Colors.accentWarm} stopOpacity="0.4" />
            </LinearGradient>
          </Defs>

          <Path
            d={bgArcPath}
            stroke={Colors.surface}
            strokeWidth={size * 0.06}
            fill="none"
            strokeLinecap="round"
          />

          {innerRings.map((ring, idx) => (
            <Path
              key={`ring-${idx}`}
              d={ring}
              stroke={Colors.surface}
              strokeWidth={1}
              fill="none"
              opacity={0.3 - idx * 0.08}
            />
          ))}

          {segments.map((seg, idx) => {
            const segProgress = idx / segments.length;
            if (segProgress > currentProgress) return null;
            return (
              <Path
                key={`seg-${idx}`}
                d={seg.path}
                stroke={seg.color}
                strokeWidth={size * 0.055}
                fill="none"
                strokeLinecap="butt"
              />
            );
          })}

          <Circle
            cx={caffeinePos.x}
            cy={caffeinePos.y}
            r={size * 0.018}
            fill={Colors.coffeeGreen}
            opacity={0.8}
          />
          <Circle
            cx={caffeinePos.x}
            cy={caffeinePos.y}
            r={size * 0.028}
            fill="none"
            stroke={Colors.coffeeGreen}
            strokeWidth={1.5}
            opacity={0.4}
          />

          {minutesSinceWake >= 0 && (
            <>
              <Circle
                cx={currentPos.x}
                cy={currentPos.y}
                r={size * 0.035}
                fill="url(#currentGlow)"
              />
              <Circle
                cx={currentPos.x}
                cy={currentPos.y}
                r={size * 0.02}
                fill={canDrinkCoffee ? Colors.coffeeGreen : '#FFF'}
              />
            </>
          )}

          {timeLabels.map((label, idx) => (
            <SvgText
              key={`label-${idx}`}
              x={label.x}
              y={label.y}
              fill={Colors.textMuted}
              fontSize={size * 0.028}
              textAnchor="middle"
              alignmentBaseline="middle"
            >
              {label.text}
            </SvgText>
          ))}
        </Svg>
      </Animated.View>
    </View>
  );
});

function interpolateColor(color1: string, color2: string, t: number): string {
  const r1 = parseInt(color1.slice(1, 3), 16);
  const g1 = parseInt(color1.slice(3, 5), 16);
  const b1 = parseInt(color1.slice(5, 7), 16);
  const r2 = parseInt(color2.slice(1, 3), 16);
  const g2 = parseInt(color2.slice(3, 5), 16);
  const b2 = parseInt(color2.slice(5, 7), 16);
  const r = Math.round(r1 + (r2 - r1) * t);
  const g = Math.round(g1 + (g2 - g1) * t);
  const b = Math.round(b1 + (b2 - b1) * t);
  return `#${r.toString(16).padStart(2, '0')}${g.toString(16).padStart(2, '0')}${b.toString(16).padStart(2, '0')}`;
}

const styles = StyleSheet.create({
  container: {
    alignItems: 'center',
    justifyContent: 'center',
  },
});
