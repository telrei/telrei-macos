import QtQuick
import QtQuick.Layouts

import Linphone

// The official Telrei logo. Set logoHeight, the width follows. onDark uses the white lettering
Item {
	id: mainItem
	property bool onDark: false
	property real logoHeight: 40
	readonly property real ratio: 3030 / 1188
	implicitHeight: logoHeight
	implicitWidth: logoHeight * ratio
	Accessible.role: Accessible.Graphic
	Accessible.name: applicationName
	Image {
		anchors.fill: parent
		fillMode: Image.PreserveAspectFit
		source: mainItem.onDark ? AppIcons.telreiLogoWhite : AppIcons.telreiLogo
		// Drawn at twice the size so it stays sharp on Retina screens
		sourceSize.height: Math.ceil(mainItem.logoHeight * 2)
		sourceSize.width: Math.ceil(mainItem.logoHeight * 2 * mainItem.ratio)
		smooth: true
		mipmap: true
	}
}
