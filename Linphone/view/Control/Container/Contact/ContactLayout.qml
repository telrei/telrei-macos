import QtQuick
import QtQuick.Effects
import QtQuick.Layouts
import QtQuick.Controls.Basic as Control
import Linphone
import UtilsCpp
import SettingsCpp
import 'qrc:/qt/qml/Linphone/view/Style/buttonStyle.js' as ButtonStyle
import "qrc:/qt/qml/Linphone/view/Control/Tool/Helper/utils.js" as Utils

ColumnLayout {
	id: mainItem
    spacing: Utils.getSizeWithScreenRatio(18)

	property FriendGui contact

	property alias button: rightButton
	property alias content: detailLayout.data
	property alias bannerContent: bannerLayout.data
	property alias secondLineContent: verticalLayoutSecondLine.data
    property real minimumWidthForSwitchintToRowLayout: Utils.getSizeWithScreenRatio(756)
    property var useVerticalLayout: true

	Item {
		Layout.fillWidth: true
		Layout.preferredHeight: person.implicitHeight
		Layout.topMargin: Utils.getSizeWithScreenRatio(46)
		ColumnLayout {
			id: person
			width: parent.width
			spacing: Utils.getSizeWithScreenRatio(10)
			Avatar {
				id: avatar
				contact: mainItem.contact
				ring: true
				Layout.alignment: Qt.AlignHCenter
				Layout.preferredWidth: Utils.getSizeWithScreenRatio(108)
				Layout.preferredHeight: Utils.getSizeWithScreenRatio(108)
				Layout.bottomMargin: Utils.getSizeWithScreenRatio(26)
			}
			ColumnLayout {
				id: bannerLayout
				Layout.fillWidth: true
				Layout.leftMargin: Utils.getSizeWithScreenRatio(34)
				Layout.rightMargin: Utils.getSizeWithScreenRatio(34)
			}
			SignalSweep {
				Layout.alignment: Qt.AlignHCenter
				Layout.topMargin: Utils.getSizeWithScreenRatio(-6)
				Layout.preferredWidth: Utils.getSizeWithScreenRatio(260)
				Layout.preferredHeight: Utils.getSizeWithScreenRatio(24)
			}
			Item {
				id: verticalLayoutSecondLine
				Layout.alignment: Qt.AlignHCenter
				Layout.preferredWidth: childrenRect.width
				Layout.preferredHeight: childrenRect.height
			}
			PresenceNoteLayout {
				visible: contact?.core.presenceNote.length > 0
				friendGui: contact
				Layout.alignment: Qt.AlignHCenter
				Layout.preferredWidth: Utils.getSizeWithScreenRatio(412)
				Layout.preferredHeight: Utils.getSizeWithScreenRatio(85)
			}
		}
		MediumButton {
			id: rightButton
			anchors.right: parent.right
			anchors.rightMargin: Utils.getSizeWithScreenRatio(22)
			y: Utils.getSizeWithScreenRatio(-24)
			style: ButtonStyle.main
		}
	}
	Rectangle {
		Layout.fillWidth: true
		Layout.leftMargin: Utils.getSizeWithScreenRatio(34)
		Layout.rightMargin: Utils.getSizeWithScreenRatio(34)
		Layout.preferredHeight: 1
		color: DefaultStyle.glass_line
	}
	StackLayout {
		id: detailLayout
		Layout.alignment: Qt.AlignCenter
        Layout.leftMargin: Utils.getSizeWithScreenRatio(34)
        Layout.rightMargin: Utils.getSizeWithScreenRatio(34)
        Layout.bottomMargin: Utils.getSizeWithScreenRatio(20)
		Layout.fillWidth: true
		Layout.fillHeight: true
	}
}
