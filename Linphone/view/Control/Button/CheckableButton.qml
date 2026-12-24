import QtQuick
import QtQml
import QtQuick.Layouts
import QtQuick.Effects
import QtQuick.Controls.Basic as Control
import Linphone
import 'qrc:/qt/qml/Linphone/view/Style/buttonStyle.js' as ButtonStyle

Button {
	id: mainItem
	property string iconUrl
	property string checkedIconUrl
	property string caption // the name under the button
	style: ButtonStyle.checkable
	borderColor: DefaultStyle.glass_line
	color: style?.color?.normal || DefaultStyle.grey_500
	pressedColor: style?.color?.pressed || DefaultStyle.grey_500
	hoveredColor: checked ? Qt.darker(pressedColor, 1.05) : style?.color?.hovered || DefaultStyle.grey_500
	backgroundColor: hovered
		? hoveredColor
		: checked
			? pressedColor
			: color
	checkable: true
	property bool accessibleCheckedState: true
	Accessible.role: Accessible.Button
	Accessible.onPressAction: {
		if (!mainItem.enabled)
			return
		mainItem.toggle()
		mainItem.toggled()
		mainItem.clicked()
	}
	Accessible.onCheckableChanged: if (!mainItem.accessibleCheckedState && Accessible.checkable) Accessible.checkable = false
	Accessible.onCheckedChanged: if (!mainItem.accessibleCheckedState && Accessible.checked) Accessible.checked = false
	Component.onCompleted: if (!accessibleCheckedState) {
		Accessible.checkable = false
		Accessible.checked = false
	}
	icon.source: checkedIconUrl && mainItem.checked ? checkedIconUrl : iconUrl
	icon.width: Math.round(width * 0.58)
	icon.height: Math.round(width * 0.58)
	contentImageColor: style?.image?.normal || DefaultStyle.grey_0
	Text {
		visible: mainItem.caption.length > 0
		anchors.horizontalCenter: parent.horizontalCenter
		anchors.top: parent.bottom
		anchors.topMargin: Math.round(mainItem.height * 0.1)
		text: mainItem.caption
		color: DefaultStyle.keypad_icon
		font.pixelSize: Math.round(mainItem.height * 0.21)
	}
}
