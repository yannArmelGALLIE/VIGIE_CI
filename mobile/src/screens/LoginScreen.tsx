import { useEffect, useMemo, useState } from 'react'
import { ActivityIndicator, KeyboardAvoidingView, Platform, Pressable, ScrollView, StyleSheet, Text, TextInput, View } from 'react-native'
import { useSafeAreaInsets } from 'react-native-safe-area-context'
import { errorText, wakeServers } from '../api'
import { Eye, EyeOff, Moon, Sun } from 'lucide-react-native'
import { BrandLogo } from '../Logo'
import { Appear } from '../motion'
import { useSession } from '../session'
import type { Palette } from '../theme'
import { Backdrop, useTheme } from '../ui'

export function LoginScreen() {
  const { colors, mode, toggle } = useTheme()
  const t = useMemo(() => palette(colors), [colors])
  const st = useMemo(() => makeStyles(colors), [colors])
  const { login } = useSession()
  const insets = useSafeAreaInsets()
  const [username, setUsername] = useState('')
  const [password, setPassword] = useState('')
  const [show, setShow] = useState(false)
  const [focus, setFocus] = useState<'user' | 'pass' | null>(null)
  const [error, setError] = useState<string | null>(null)
  const [busy, setBusy] = useState(false)

  // Les serveurs démarrent pendant que l'ASC saisit ses identifiants.
  useEffect(() => { wakeServers() }, [])

  async function submit() {
    if (!username.trim() || !password) {
      setError('Saisissez votre identifiant et votre mot de passe.')
      return
    }
    setBusy(true)
    setError(null)
    try {
      await login(username.trim(), password)
    } catch (err) {
      setError(errorText(err))
    } finally {
      setBusy(false)
    }
  }

  return (
    <KeyboardAvoidingView style={{ flex: 1, backgroundColor: t.bg }} behavior={Platform.OS === 'ios' ? 'padding' : undefined}>
      <Backdrop />

      <ScrollView
        contentContainerStyle={{ flexGrow: 1, paddingHorizontal: 24, paddingTop: insets.top + 16, paddingBottom: insets.bottom + 24 }}
        keyboardShouldPersistTaps="handled"
      >
        <View style={st.brandRow}>
          <BrandLogo size={30} />
          <Pressable
            onPress={toggle}
            accessibilityRole="button"
            accessibilityLabel={mode === 'dark' ? 'Passer en mode clair' : 'Passer en mode sombre'}
            hitSlop={8}
            style={[st.themeBtn]}
          >
            {mode === 'dark' ? <Sun size={20} color={t.ink} /> : <Moon size={20} color={t.ink} />}
          </Pressable>
        </View>

        <Appear index={0}>
          <Text style={st.title}>Bienvenue</Text>
          <Text style={st.subtitle}>Signalez des symptômes et recevez les alertes de votre zone.</Text>
        </Appear>

        <Appear index={1} from={{ y: 20 }}>
          <Text style={[st.label, { marginBottom: 10 }]}>Agent de santé communautaire</Text>
        </Appear>

        <Appear index={2} from={{ y: 24 }}>
          <View style={st.card}>
            {error && (
              <View style={st.error} accessibilityRole="alert">
                <Text style={{ color: t.danger, fontSize: 15 }}>{error}</Text>
              </View>
            )}

            <Text style={st.label}>Identifiant <Text style={st.star}>*</Text></Text>
            <TextInput
              style={[st.input, focus === 'user' && st.inputFocus]}
              value={username}
              onChangeText={setUsername}
              onFocus={() => setFocus('user')}
              onBlur={() => setFocus(null)}
              autoCapitalize="none"
              autoCorrect={false}
              autoComplete="username"
              textContentType="username"
              placeholder="Votre identifiant"
              placeholderTextColor="#9AAAB0"
              returnKeyType="next"
            />

            <Text style={[st.label, { marginTop: 16 }]}>Mot de passe <Text style={st.star}>*</Text></Text>
            <View style={[st.input, st.passRow, focus === 'pass' && st.inputFocus]}>
              <TextInput
                style={st.passInput}
                value={password}
                onChangeText={setPassword}
                onFocus={() => setFocus('pass')}
                onBlur={() => setFocus(null)}
                secureTextEntry={!show}
                autoComplete="password"
                textContentType="password"
                placeholder="Votre mot de passe"
                placeholderTextColor="#9AAAB0"
                returnKeyType="go"
                onSubmitEditing={submit}
              />
              <Pressable
                onPress={() => setShow((v) => !v)}
                hitSlop={10}
                accessibilityRole="button"
                accessibilityLabel={show ? 'Masquer le mot de passe' : 'Afficher le mot de passe'}
              >
                {show ? <EyeOff size={22} color={t.muted} /> : <Eye size={22} color={t.muted} />}
              </Pressable>
            </View>

            <Pressable
              accessibilityRole="button"
              onPress={submit}
              disabled={busy}
              style={({ pressed }) => [st.primary, { opacity: pressed ? 0.88 : 1 }]}
            >
              {busy ? <ActivityIndicator color="#fff" /> : <Text style={st.primaryText}>Se connecter</Text>}
            </Pressable>
          </View>

        </Appear>

        <Text style={st.foot}>Compte ASC fourni par l’administrateur de votre district.</Text>
      </ScrollView>
    </KeyboardAvoidingView>
  )
}

/** Raccourcis de couleurs de l'écran, tirés du thème courant. */
function palette(c: Palette) {
  return { bg: c.bg, brand: c.brand, brandDark: c.brandDark, ink: c.text, muted: c.muted, field: c.field, line: c.line, danger: c.danger, dangerSoft: c.dangerSoft }
}

function makeStyles(c: Palette) {
  const t = palette(c)
  return StyleSheet.create({
  brandRow: { flexDirection: 'row', alignItems: 'center', justifyContent: 'space-between', gap: 10, marginBottom: 36 },
  themeBtn: { width: 44, height: 44, borderRadius: 22, alignItems: 'center', justifyContent: 'center', backgroundColor: c.glass, borderWidth: 1, borderColor: c.line },
  title: { color: t.ink, fontSize: 38, fontWeight: '800', letterSpacing: -0.5 },
  subtitle: { color: t.muted, fontSize: 16, marginTop: 6, marginBottom: 24, lineHeight: 22 },
  card: {
    backgroundColor: c.glass, borderRadius: 28, padding: 20, borderWidth: 1, borderColor: c.line,
    shadowColor: c.shadow, shadowOpacity: 0.08, shadowRadius: 24, shadowOffset: { width: 0, height: 10 }, elevation: 2,
  },
  error: { backgroundColor: t.dangerSoft, borderRadius: 14, padding: 12, marginBottom: 14 },
  label: { color: t.ink, fontSize: 15, fontWeight: '600', marginBottom: 8 },
  star: { color: c.accent },
  input: {
    minHeight: 54, borderRadius: 16, backgroundColor: t.field, borderWidth: 1.5, borderColor: t.line, paddingHorizontal: 16,
    fontSize: 16, color: t.ink,
  },
  inputFocus: { borderColor: t.brand, backgroundColor: c.surface },
  passRow: { flexDirection: 'row', alignItems: 'center', gap: 10 },
  passInput: { flex: 1, fontSize: 16, color: t.ink, minHeight: 50 },
  primary: { marginTop: 24, minHeight: 56, borderRadius: 999, backgroundColor: t.brand, alignItems: 'center', justifyContent: 'center' },
  primaryText: { color: '#fff', fontSize: 17, fontWeight: '700' },
  foot: { color: t.muted, textAlign: 'center', marginTop: 24, fontSize: 14 },
})
}
