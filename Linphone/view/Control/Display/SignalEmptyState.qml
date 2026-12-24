import QtQuick
import Linphone
import 'qrc:/qt/qml/Linphone/view/Control/Tool/Helper/utils.js' as Utils

// Glowing signal rings for screens that have nothing to show yet
Item {
	id: mainItem
	property string icon: AppIcons.usersThree
	implicitWidth: Utils.getSizeWithScreenRatio(330)
	implicitHeight: Utils.getSizeWithScreenRatio(300)
	readonly property real k: height / 300
	Accessible.ignored: true
	Repeater {
		model: [{r: 146, o: 0.25}, {r: 114, o: 0.45}, {r: 84, o: 0.75}]
		Rectangle {
			anchors.centerIn: parent
			width: modelData.r * 2 * mainItem.k
			height: width
			radius: width / 2
			color: "#142997FF"
			border.color: Qt.alpha(DefaultStyle.telrei_blue, modelData.o)
			border.width: 1.6 * mainItem.k
			SequentialAnimation on scale {
				running: mainItem.visible
				loops: Animation.Infinite
				PauseAnimation { duration: (2 - index) * 260 }
				NumberAnimation { to: 1.03; duration: 1500; easing.type: Easing.InOutSine }
				NumberAnimation { to: 1; duration: 1500; easing.type: Easing.InOutSine }
				PauseAnimation { duration: index * 260 }
			}
		}
	}
	Rectangle {
		anchors.centerIn: parent
		width: 108 * mainItem.k
		height: width
		radius: width / 2
		gradient: Gradient {
			GradientStop { position: 0; color: "#5DB4FF" }
			GradientStop { position: 1; color: "#1677E0" }
		}
		EffectImage {
			anchors.centerIn: parent
			width: 58 * mainItem.k
			height: width
			imageSource: mainItem.icon
			colorizationColor: DefaultStyle.grey_0
		}
	}
	Repeater {
		model: [{x: 82, y: 73, i: AppIcons.phone}, {x: 279, y: 143, i: AppIcons.chatTeardropText}, {x: 105, y: 247, i: AppIcons.voicemail}]
		Rectangle {
			x: mainItem.width / 2 + (modelData.x - 165) * mainItem.k - width / 2
			y: modelData.y * mainItem.k - height / 2
			width: 40 * mainItem.k
			height: width
			radius: width / 2
			color: DefaultStyle.key
			border.color: "#5DB4FF"
			border.width: 1.6 * mainItem.k
			EffectImage {
				anchors.centerIn: parent
				width: 21 * mainItem.k
				height: width
				imageSource: modelData.i
				colorizationColor: "#BFE0FF"
			}
		}
	}
}
