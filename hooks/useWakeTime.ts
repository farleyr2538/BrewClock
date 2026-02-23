import { useState, useEffect, useCallback, useMemo } from 'react';
import AsyncStorage from '@react-native-async-storage/async-storage';
import { useQuery, useMutation, useQueryClient } from '@tanstack/react-query';
import createContextHook from '@nkzw/create-context-hook';

const WAKE_TIME_KEY = 'cortisol_wake_time';
const CAFFEINE_DELAY_KEY = 'cortisol_caffeine_delay';

const DAILY_WAKE_DATE_KEY = 'cortisol_daily_wake_date';
const BEDTIME_KEY = 'cortisol_bedtime';
const CLEARANCE_HOURS_KEY = 'cortisol_clearance_hours';
const CAFFEINE_MG_KEY = 'cortisol_caffeine_mg';

interface WakeTimeData {
  hour: number;
  minute: number;
}

interface BedtimeData {
  hour: number;
  minute: number;
}

function getTodayDateString(): string {
  const now = new Date();
  return `${now.getFullYear()}-${String(now.getMonth() + 1).padStart(2, '0')}-${String(now.getDate()).padStart(2, '0')}`;
}

export const [WakeTimeProvider, useWakeTime] = createContextHook(() => {
  const queryClient = useQueryClient();
  const [wakeHour, setWakeHour] = useState<number>(8);
  const [wakeMinute, setWakeMinute] = useState<number>(0);
  const [bedtimeHour, setBedtimeHour] = useState<number>(22);
  const [bedtimeMinute, setBedtimeMinute] = useState<number>(30);
  const [caffeineDelay, setCaffeineDelayState] = useState<number>(90);

  const [needsDailyWakeTime, setNeedsDailyWakeTime] = useState<boolean>(false);
  const [caffeineClearanceHours, setCaffeineClearanceHoursState] = useState<number>(6);
  const [caffeineMg, setCaffeineMgState] = useState<number>(95);

  const wakeTimeQuery = useQuery({
    queryKey: ['wakeTime'],
    queryFn: async (): Promise<WakeTimeData> => {
      const stored = await AsyncStorage.getItem(WAKE_TIME_KEY);
      if (stored) {
        return JSON.parse(stored);
      }
      return { hour: 8, minute: 0 };
    },
  });

  const delayQuery = useQuery({
    queryKey: ['caffeineDelay'],
    queryFn: async (): Promise<number> => {
      const stored = await AsyncStorage.getItem(CAFFEINE_DELAY_KEY);
      if (stored) {
        return JSON.parse(stored);
      }
      return 90;
    },
  });

  const bedtimeQuery = useQuery({
    queryKey: ['bedtime'],
    queryFn: async (): Promise<BedtimeData> => {
      const stored = await AsyncStorage.getItem(BEDTIME_KEY);
      if (stored) {
        return JSON.parse(stored);
      }
      return { hour: 22, minute: 30 };
    },
  });

  const clearanceHoursQuery = useQuery({
    queryKey: ['clearanceHours'],
    queryFn: async (): Promise<number> => {
      const stored = await AsyncStorage.getItem(CLEARANCE_HOURS_KEY);
      if (stored) return JSON.parse(stored);
      return 6;
    },
  });

  const caffeineMgQuery = useQuery({
    queryKey: ['caffeineMg'],
    queryFn: async (): Promise<number> => {
      const stored = await AsyncStorage.getItem(CAFFEINE_MG_KEY);
      if (stored) return JSON.parse(stored);
      return 95;
    },
  });

  const dailyWakeDateQuery = useQuery({
    queryKey: ['dailyWakeDate'],
    queryFn: async (): Promise<string | null> => {
      const stored = await AsyncStorage.getItem(DAILY_WAKE_DATE_KEY);
      return stored;
    },
  });

  useEffect(() => {
    if (!dailyWakeDateQuery.isLoading) {
      const today = getTodayDateString();
      const lastSet = dailyWakeDateQuery.data;
      console.log('[WakeTime] Daily check - today:', today, 'lastSet:', lastSet);
      if (lastSet !== today) {
        setNeedsDailyWakeTime(true);
      } else {
        setNeedsDailyWakeTime(false);
      }
    }
  }, [dailyWakeDateQuery.data, dailyWakeDateQuery.isLoading]);



  useEffect(() => {
    if (wakeTimeQuery.data) {
      setWakeHour(wakeTimeQuery.data.hour);
      setWakeMinute(wakeTimeQuery.data.minute);
    }
  }, [wakeTimeQuery.data]);

  useEffect(() => {
    if (delayQuery.data !== undefined) {
      setCaffeineDelayState(delayQuery.data);
    }
  }, [delayQuery.data]);

  useEffect(() => {
    if (bedtimeQuery.data) {
      setBedtimeHour(bedtimeQuery.data.hour);
      setBedtimeMinute(bedtimeQuery.data.minute);
    }
  }, [bedtimeQuery.data]);

  useEffect(() => {
    if (clearanceHoursQuery.data !== undefined) {
      setCaffeineClearanceHoursState(clearanceHoursQuery.data);
    }
  }, [clearanceHoursQuery.data]);

  useEffect(() => {
    if (caffeineMgQuery.data !== undefined) {
      setCaffeineMgState(caffeineMgQuery.data);
    }
  }, [caffeineMgQuery.data]);



  const saveMutation = useMutation({
    mutationFn: async (data: WakeTimeData) => {
      await AsyncStorage.setItem(WAKE_TIME_KEY, JSON.stringify(data));
      return data;
    },
    onSuccess: () => {
      queryClient.invalidateQueries({ queryKey: ['wakeTime'] });
    },
  });

  const saveDelayMutation = useMutation({
    mutationFn: async (delay: number) => {
      await AsyncStorage.setItem(CAFFEINE_DELAY_KEY, JSON.stringify(delay));
      return delay;
    },
    onSuccess: () => {
      queryClient.invalidateQueries({ queryKey: ['caffeineDelay'] });
    },
  });

  const saveDailyDateMutation = useMutation({
    mutationFn: async (dateStr: string) => {
      await AsyncStorage.setItem(DAILY_WAKE_DATE_KEY, dateStr);
      return dateStr;
    },
    onSuccess: () => {
      queryClient.invalidateQueries({ queryKey: ['dailyWakeDate'] });
    },
  });

  const saveClearanceHoursMutation = useMutation({
    mutationFn: async (hours: number) => {
      await AsyncStorage.setItem(CLEARANCE_HOURS_KEY, JSON.stringify(hours));
      return hours;
    },
    onSuccess: () => {
      queryClient.invalidateQueries({ queryKey: ['clearanceHours'] });
    },
  });

  const saveCaffeineMgMutation = useMutation({
    mutationFn: async (mg: number) => {
      await AsyncStorage.setItem(CAFFEINE_MG_KEY, JSON.stringify(mg));
      return mg;
    },
    onSuccess: () => {
      queryClient.invalidateQueries({ queryKey: ['caffeineMg'] });
    },
  });

  const saveBedtimeMutation = useMutation({
    mutationFn: async (data: BedtimeData) => {
      await AsyncStorage.setItem(BEDTIME_KEY, JSON.stringify(data));
      return data;
    },
    onSuccess: () => {
      queryClient.invalidateQueries({ queryKey: ['bedtime'] });
    },
  });

  const setWakeTime = useCallback((hour: number, minute: number) => {
    setWakeHour(hour);
    setWakeMinute(minute);
    saveMutation.mutate({ hour, minute });
  }, [saveMutation]);

  const setBedtime = useCallback((hour: number, minute: number) => {
    setBedtimeHour(hour);
    setBedtimeMinute(minute);
    saveBedtimeMutation.mutate({ hour, minute });
  }, [saveBedtimeMutation]);

  const confirmDailyWakeTime = useCallback((hour: number, minute: number, bedHour: number, bedMinute: number) => {
    setWakeHour(hour);
    setWakeMinute(minute);
    setBedtimeHour(bedHour);
    setBedtimeMinute(bedMinute);
    saveMutation.mutate({ hour, minute });
    saveBedtimeMutation.mutate({ hour: bedHour, minute: bedMinute });
    const today = getTodayDateString();
    saveDailyDateMutation.mutate(today);
    setNeedsDailyWakeTime(false);
    console.log('[WakeTime] Daily wake time confirmed:', hour, ':', minute, 'bedtime:', bedHour, ':', bedMinute);
  }, [saveMutation, saveBedtimeMutation, saveDailyDateMutation]);

  const setCaffeineDelay = useCallback((delay: number) => {
    setCaffeineDelayState(delay);
    saveDelayMutation.mutate(delay);
  }, [saveDelayMutation]);

  const setCaffeineClearanceHours = useCallback((hours: number) => {
    setCaffeineClearanceHoursState(hours);
    saveClearanceHoursMutation.mutate(hours);
  }, [saveClearanceHoursMutation]);

  const setCaffeineMg = useCallback((mg: number) => {
    setCaffeineMgState(mg);
    saveCaffeineMgMutation.mutate(mg);
  }, [saveCaffeineMgMutation]);

  const wakeTimeDate = useMemo(() => {
    const now = new Date();
    const wake = new Date(now);
    wake.setHours(wakeHour, wakeMinute, 0, 0);
    if (wake > now) {
      wake.setDate(wake.getDate() - 1);
    }
    return wake;
  }, [wakeHour, wakeMinute]);

  const caffeineTimeDate = useMemo(() => {
    const caffeine = new Date(wakeTimeDate);
    caffeine.setMinutes(caffeine.getMinutes() + caffeineDelay);
    return caffeine;
  }, [wakeTimeDate, caffeineDelay]);

  const bedtimeDate = useMemo(() => {
    const now = new Date();
    const bed = new Date(now);
    bed.setHours(bedtimeHour, bedtimeMinute, 0, 0);
    if (bed.getTime() <= wakeTimeDate.getTime()) {
      bed.setDate(bed.getDate() + 1);
    }
    return bed;
  }, [bedtimeHour, bedtimeMinute, wakeTimeDate]);

  const isLoading = wakeTimeQuery.isLoading || delayQuery.isLoading || dailyWakeDateQuery.isLoading || bedtimeQuery.isLoading || clearanceHoursQuery.isLoading || caffeineMgQuery.isLoading;

  return {
    wakeHour,
    wakeMinute,
    bedtimeHour,
    bedtimeMinute,
    caffeineDelay,
    caffeineClearanceHours,
    caffeineMg,
    wakeTimeDate,
    caffeineTimeDate,
    bedtimeDate,
    needsDailyWakeTime,
    setWakeTime,
    setBedtime,
    setCaffeineDelay,
    setCaffeineClearanceHours,
    setCaffeineMg,
    confirmDailyWakeTime,
    isLoading,
  };
});
