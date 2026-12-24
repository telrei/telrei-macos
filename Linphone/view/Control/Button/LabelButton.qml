import QtQuick
import QtQuick.Controls.Basic as Control
import QtQuick.Effects
import QtQuick.Layouts
import Linphone
import 'qrc:/qt/qml/Linphone/view/Style/buttonStyle.js' as ButtonStyle
import "qrc:/qt/qml/Linphone/view/Control/Tool/Helper/utils.js" as Utils

ColumnLayout {
	id: labelButton
	// property alias image: buttonImg
	property alias button: button
	property alias text: text
	property string label
	property bool primary: false // the glowing blue one
	spacing: Utils.getSizeWithScreenRatio(8)
	Button {
		id: button
		Layout.alignment: Qt.AlignHCenter
		Layout.preferredWidth: Utils.getSizeWithScreenRatio(64)
		Layout.preferredHeight: Utils.getSizeWithScreenRatio(64)
		topPadding: Utils.getSizeWithScreenRatio(16)
		bottomPadding: Utils.getSizeWithScreenRatio(16)
		leftPadding: Utils.getSizeWithScreenRatio(16)
		rightPadding: Utils.getSizeWithScreenRatio(16)
		contentImageColor: DefaultStyle.grey_0
		radius: Utils.getSizeWithScreenRatio(40)
		style: ButtonStyle.grey
		background: Rectangle {
			radius: width / 2
			gradient: Gradient {
				GradientStop { position: 0; color: labelButton.primary ? (button.hovered ? "#6CBDFF" : "#4FB0FF") : button.hovered ? "#25498E" : "#1D3A72" }
				GradientStop { position: 1; color: labelButton.primary ? "#1677E0" : button.hovered ? "#17376F" : "#122A57" }
			}
			border.color: button.keyboardFocus ? "white" : DefaultStyle.glass_line
			border.width: button.keyboardFocus ? 2 : 1
			opacity: button.pressed ? 0.8 : 1
		}
		Accessible.name: labelButton.label
	}
	Text {
		id: text
		Layout.alignment: Qt.AlignHCenter
		text: labelButton.label
		color: DefaultStyle.keypad_icon
		font {
			pixelSize: Typography.p1.pixelSize
			weight: Typography.p1.weight
		}
	}
}
