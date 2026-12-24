import QtQuick
import QtQuick.Effects
import Linphone
import 'qrc:/qt/qml/Linphone/view/Control/Tool/Helper/utils.js' as Utils

// The see through navy card with a thin blue line around it
Item {
	id: mainItem
	property real radius: Utils.getSizeWithScreenRatio(22)
	property color color: DefaultStyle.glass
	property color borderColor: DefaultStyle.glass_line
	RectangularShadow {
		anchors.fill: parent
		radius: mainItem.radius
		offset.y: Utils.getSizeWithScreenRatio(18)
		blur: Utils.getSizeWithScreenRatio(44)
		color: "#80030A1C"
	}
	Rectangle {
		anchors.fill: parent
		radius: mainItem.radius
		color: mainItem.color
		border.color: mainItem.borderColor
		border.width: 1
	}
}
