pragma Singleton

import QtQuick

QtObject {
    property QtObject color: QtObject {
        readonly property color transparent: 'transparent'

        readonly property color textPrimary: '#EEEFF1'
        readonly property color textSecondary: '#EEEFF1'
        readonly property color textTertiary: '#AEB4BF'
        readonly property color textQuaternary: '#8E95A1'
        readonly property color textInverted: '#1A0B02'
        readonly property color textAccent: '#FF8740'
        readonly property color textInfoInverse: '#0369A1'
        readonly property color textStaticWhite: '#FFFFFF'

        readonly property color bgBase: '#0B0C0F'
        readonly property color bgSurface: '#15171C'
        readonly property color bgSurfaceAlt: '#1B1E24'
        readonly property color bgSheet: '#242830'
        readonly property color bgPanel: '#3A3F4B'
        readonly property color bgPanelAlt: '#52525B'
        readonly property color bgOverlay: '#A8040507'
        readonly property color bgStateLayer: '#14FAFAFA'
        readonly property color bgStateLayerPressed: '#1AFAFAFA'
        readonly property color bgStateLayerAccent: '#21FF6A1A'
        readonly property color bgSurfaceInverse: '#E4E4E7'
        readonly property color bgSurfaceInverseAlt: '#D4D4D8'
        readonly property color bgControlTrack: '#242830'
        readonly property color bgField: '#1B1E24'
        readonly property color bgSelected: '#1B1E24'
        readonly property color bgAccentSubtle: '#61FF6A1A'
        readonly property color bgStaticWhite: '#FFFFFF'

        readonly property color bgAction: '#FF6A1A'
        readonly property color bgActionHover: '#FF8740'
        readonly property color bgActionPress: '#FF8740'

        readonly property color borderFaint: '#2A2E37'
        readonly property color borderSoft: '#3A3F4B'
        readonly property color borderMedium: '#52525B'
        readonly property color borderBold: '#A1A1AA'
        readonly property color borderEmphasis: '#E4E4E7'
        readonly property color borderAccent: '#FF6A1A'
        readonly property color borderField: '#3A3F4B'
        readonly property color borderFocus: '#E4E4E7'

        readonly property color accentLight: '#FF8740'
        readonly property color accentDefault: '#FF6A1A'
        readonly property color accentDark: '#C2410C'
        readonly property color accentDeep: '#78350F'

        readonly property color statusDestructive: '#F87171'
        readonly property color statusWarning: '#FBBF24'
        readonly property color statusSuccess: '#34D399'

        readonly property color promoRecommendation: '#B49CFC'
        readonly property color promoUpdate: '#38BDF8'
        readonly property color promoOverlay: '#148B5CF6'
        readonly property color promoPink: '#DB2777'
        readonly property color promoPinkDeep: '#9D174D'

        readonly property color iconDefault: '#EEEFF1'
        readonly property color iconSecondary: '#AEB4BF'
        readonly property color iconTertiary: '#3A3F4B'
        readonly property color iconInverted: '#1A0B02'

        readonly property color shadowLayer1: '#26000000'
        readonly property color shadowLayer2: '#4D000000'
        readonly property color shadowGlow: '#FF6A1A'
    }
}
