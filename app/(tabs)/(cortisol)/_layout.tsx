import { Stack } from 'expo-router';
import Colors from '@/constants/colors';

export default function CortisolLayout() {
  return (
    <Stack
      screenOptions={{
        headerShown: false,
        contentStyle: { backgroundColor: Colors.bg },
      }}
    />
  );
}
