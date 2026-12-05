// Logo officiel VIGIE CI : « VIGIE » vert, « CI » orange, ligne de pouls verte.
// Redessiné (texte + tracé vectoriel) pour rester net à toute taille ; original : assets/logo-vigie-ci.jpg.
import { Text, View } from 'react-native'
import Svg, { Path } from 'react-native-svg'
import { useTheme } from './theme'

export function BrandLogo({ size = 26 }: { size?: number }) {
  const { colors } = useTheme()
  return (
    <View accessible accessibilityRole="image" accessibilityLabel="VIGIE CI" style={{ flexDirection: 'row', alignItems: 'center' }}>
      <Text style={{ fontSize: size, fontWeight: '900', color: colors.logoGreen, letterSpacing: -0.3 }}>
        VIGIE <Text style={{ color: colors.accent }}>CI</Text>
      </Text>
      <Svg width={size * 1.6} height={size * 0.6} viewBox="0 0 44 16" style={{ marginLeft: size * 0.1 }}>
        <Path d="M1 8h13l3-5 4 10 4-8 2.5 3H43" fill="none" stroke={colors.logoGreen} strokeWidth={2.4} strokeLinecap="round" strokeLinejoin="round" />
      </Svg>
    </View>
  )
}
