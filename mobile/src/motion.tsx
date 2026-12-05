// Animations d'apparition (API Animated intégrée, pilote natif) — sans dépendance.
// Respecte le réglage d'accessibilité « Réduire les animations » du téléphone.
import { useEffect, useState, type ReactNode } from 'react'
import { AccessibilityInfo, Animated, Easing, LayoutAnimation, type StyleProp, type ViewStyle } from 'react-native'

/** Durées (ms) des animations de l'application. */
export const MOTION = { appear: 650, stagger: 110, screen: 550, nav: 480 }

let reduceMotion = false
/** Réglage système « Réduire les animations ». */
export const prefersReducedMotion = () => reduceMotion
AccessibilityInfo.isReduceMotionEnabled()
  .then((v) => { reduceMotion = v })
  .catch(() => {})
AccessibilityInfo.addEventListener('reduceMotionChanged', (v) => { reduceMotion = v })

/**
 * Fait apparaître son contenu (fondu + glissement) au montage.
 * `index` décale le départ pour un effet « en cascade » dans les listes.
 */
export function Appear({ children, index = 0, from = { x: 0, y: 18 }, duration = MOTION.appear, style }: {
  children: ReactNode
  index?: number
  from?: { x?: number; y?: number }
  duration?: number
  style?: StyleProp<ViewStyle>
}) {
  const [progress] = useState(() => new Animated.Value(reduceMotion ? 1 : 0))
  useEffect(() => {
    const anim = Animated.timing(progress, {
      toValue: 1,
      duration,
      delay: Math.min(index, 8) * MOTION.stagger,
      easing: Easing.out(Easing.cubic),
      useNativeDriver: true,
    })
    anim.start()
    return () => anim.stop()
  }, [progress, duration, index])

  const translateX = progress.interpolate({ inputRange: [0, 1], outputRange: [from.x ?? 0, 0] })
  const translateY = progress.interpolate({ inputRange: [0, 1], outputRange: [from.y ?? 0, 0] })
  return <Animated.View style={[style, { opacity: progress, transform: [{ translateX }, { translateY }] }]}>{children}</Animated.View>
}

/** Anime le prochain changement de mise en page (ex. pastille d'onglet qui s'élargit). */
export function animateLayout() {
  if (reduceMotion) return
  LayoutAnimation.configureNext(LayoutAnimation.create(MOTION.nav, LayoutAnimation.Types.easeInEaseOut, LayoutAnimation.Properties.opacity))
}
