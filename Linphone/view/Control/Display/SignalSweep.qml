import QtQuick
import QtQuick.Shapes
import Linphone

// The thin blue line with a bright dot at the end, from the Telrei sign in screen
Item {
	id: mainItem
	implicitWidth: 260
	implicitHeight: width * 34 / 380
	readonly property real k: width / 380
	Accessible.ignored: true
	Shape {
		anchors.fill: parent
		preferredRendererType: Shape.CurveRenderer
		ShapePath {
			strokeWidth: 0
			strokeColor: "transparent"
			fillGradient: LinearGradient {
				x1: 0; y1: 0; x2: mainItem.width; y2: 0
				GradientStop { position: 0; color: "#002997FF" }
				GradientStop { position: 0.35; color: "#2997FF" }
				GradientStop { position: 0.8; color: "#A5D6FF" }
				GradientStop { position: 1; color: "#FFFFFF" }
			}
			startX: 12 * mainItem.k; startY: 25 * mainItem.k
			PathQuad { x: 366 * mainItem.k; y: 13.2 * mainItem.k; controlX: 190 * mainItem.k; controlY: -3 * mainItem.k }
			PathLine { x: 366 * mainItem.k; y: 15.2 * mainItem.k }
			PathQuad { x: 12 * mainItem.k; y: 25 * mainItem.k; controlX: 190 * mainItem.k; controlY: 5 * mainItem.k }
		}
	}
	Rectangle {
		width: 18 * mainItem.k
		height: width
		radius: width / 2
		x: 367 * mainItem.k - width / 2
		y: 14.2 * mainItem.k - width / 2
		color: "#402997FF"
	}
	Rectangle {
		width: 8 * mainItem.k
		height: width
		radius: width / 2
		x: 367 * mainItem.k - width / 2
		y: 14.2 * mainItem.k - width / 2
		color: "white"
	}
}
