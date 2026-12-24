import QtQuick
import QtQuick.Controls.Basic as Control
import QtQuick.Layouts
import QtQuick.Effects
import Linphone
import CustomControls 1.0
import 'qrc:/qt/qml/Linphone/view/Control/Tool/Helper/utils.js' as Utils

Item {
	id: mainItem
    height: visible ? Utils.getSizeWithScreenRatio(76) : 0
	anchors.right: parent.right
	anchors.left: parent.left
	property bool keyboardOtherFocus: FocusHelper.keyboardFocus || FocusHelper.otherFocus

	property string titleText
	property string subTitleText
	property string iconUrl: AppIcons.settings
	property bool isSelected: false
	property bool isFirst: false
	property bool isLast: false
	
	signal selected()

	Accessible.name: titleText
	Accessible.role: Accessible.ListItem
	Accessible.focusable: true
	Accessible.onPressAction: mainItem.selected()
	
	Keys.onPressed: (event)=>{
		if(event.key == Qt.Key_Space || event.key == Qt.Key_Return || event.key == Qt.Key_Enter){
			mainItem.selected()
		}
	}
	MouseArea {
		id: mouseArea
		hoverEnabled: true
		anchors.fill: parent
		Rectangle {
			id: background
			anchors.fill: parent
			topLeftRadius: mainItem.isFirst ? Utils.getSizeWithScreenRatio(21) : 0
			topRightRadius: topLeftRadius
			bottomLeftRadius: mainItem.isLast ? Utils.getSizeWithScreenRatio(21) : 0
			bottomRightRadius: bottomLeftRadius
			gradient: Gradient {
				orientation: Gradient.Horizontal
				GradientStop { position: 0; color: mainItem.isSelected ? "#661A5FC9" : mouseArea.containsMouse ? "#1D2997FF" : "transparent" }
				GradientStop { position: 1; color: mainItem.isSelected ? "#2E2997FF" : mouseArea.containsMouse ? "#1D2997FF" : "transparent" }
			}
			border.color: "white"
			border.width: mainItem.keyboardOtherFocus ? Utils.getSizeWithScreenRatio(2) : 0
			Rectangle {
				visible: mainItem.isSelected
				width: Utils.getSizeWithScreenRatio(3)
				height: parent.height - (mainItem.isFirst || mainItem.isLast ? Utils.getSizeWithScreenRatio(42) : 0)
				anchors.verticalCenter: parent.verticalCenter
				color: DefaultStyle.telrei_blue
			}
			Rectangle {
				visible: !mainItem.isLast
				anchors.bottom: parent.bottom
				width: parent.width
				height: 1
				color: DefaultStyle.line
			}
		}
		onClicked: {
			mainItem.selected()
		}
	}
	RowLayout {
		visible: mainItem.visible
		anchors.fill: parent
		anchors.leftMargin: Utils.getSizeWithScreenRatio(20)
		anchors.rightMargin: Utils.getSizeWithScreenRatio(18)
		spacing: Utils.getSizeWithScreenRatio(15)
		Rectangle {
			Layout.preferredWidth: Utils.getSizeWithScreenRatio(40)
			Layout.preferredHeight: Utils.getSizeWithScreenRatio(40)
			radius: Utils.getSizeWithScreenRatio(12)
			color: DefaultStyle.key
			EffectImage {
				anchors.centerIn: parent
				width: Utils.getSizeWithScreenRatio(21)
				height: width
				imageSource: mainItem.iconUrl
				colorizationColor: "#7FBCFF"
			}
		}
		ColumnLayout {
			Layout.fillWidth: true
			spacing: Utils.getSizeWithScreenRatio(3)
			Text {
				Layout.fillWidth: true
				text: mainItem.titleText
				maximumLineCount: 1
				color: DefaultStyle.main2_800
				font.pixelSize: Utils.getSizeWithScreenRatio(15.5)
				font.weight: Font.DemiBold
			}
			Text {
				visible: text.length > 0
				Layout.fillWidth: true
				text: mainItem.subTitleText
				maximumLineCount: 1
				color: DefaultStyle.main2_500_main
				font.pixelSize: Utils.getSizeWithScreenRatio(13)
			}
		}
		EffectImage {
			Layout.preferredWidth: Utils.getSizeWithScreenRatio(17)
			Layout.preferredHeight: Utils.getSizeWithScreenRatio(17)
			imageSource: AppIcons.rightArrow
			colorizationColor: DefaultStyle.main2_400
		}
	}
}
