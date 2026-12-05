import { StatusBar } from 'expo-status-bar'
import { View } from 'react-native'
import { SafeAreaProvider } from 'react-native-safe-area-context'
import { LoginScreen } from './src/screens/LoginScreen'
import { MainScreen } from './src/screens/MainScreen'
import { SessionProvider, useSession } from './src/session'
import { ThemeProvider, useTheme } from './src/theme'
import { Loading } from './src/ui'

function Root() {
  const { user, ready } = useSession()
  const { mode, colors } = useTheme()
  return (
    <View style={{ flex: 1, backgroundColor: colors.bg }}>
      <StatusBar style={mode === 'dark' ? 'light' : 'dark'} />
      {!ready ? (
        <Loading />
      ) : user ? (
        <MainScreen />
      ) : (
        <LoginScreen />
      )}
    </View>
  )
}

export default function App() {
  return (
    <SafeAreaProvider>
      <ThemeProvider>
        <SessionProvider>
          <Root />
        </SessionProvider>
      </ThemeProvider>
    </SafeAreaProvider>
  )
}
