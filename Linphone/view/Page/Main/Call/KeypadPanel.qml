import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import QtQuick.Controls.Basic as Control
import Linphone
import UtilsCpp
import SettingsCpp
import 'qrc:/qt/qml/Linphone/view/Style/buttonStyle.js' as ButtonStyle
import 'qrc:/qt/qml/Linphone/view/Control/Tool/Helper/utils.js' as Utils

// The big Telrei keypad beside the recent calls
FocusScope {
	id: mainItem
	property AccountProxy accountProxy
	property alias text: number.text
	signal recordingsRequested()
	readonly property real u: Utils.getSizeWithScreenRatio(100) / 100
	// The keys shrink on a small window so that everything stays visible
	readonly property real keySize: Math.max(46 * u, Math.min(80 * u, (height - 282 * u) / 5))

	function call() {
		if (number.text.trim().length > 0) UtilsCpp.createCall(number.text.trim())
	}
	function press(key) {
		number.insert(number.cursorPosition, key)
	}
	function clear() { number.text = "" }

	GlassPanel { anchors.fill: parent }

	component Key: Button {
		id: key
		property string digit
		property string letters
		Layout.preferredWidth: mainItem.keySize
		Layout.preferredHeight: mainItem.keySize
		radius: width / 2
		focusPolicy: Qt.NoFocus
		activeFocusOnTab: false
		Accessible.name: digit
		background: Rectangle {
			radius: width / 2
			gradient: Gradient {
				GradientStop { position: 0; color: key.pressed ? "#2997FF" : key.hovered ? "#25498E" : "#1C3B78" }
				GradientStop { position: 1; color: key.pressed ? "#1677E0" : key.hovered ? "#17376F" : "#102752" }
			}
			border.color: DefaultStyle.glass_line
			border.width: 1
		}
		contentItem: Item {
			Column {
				anchors.centerIn: parent
				Text {
					anchors.horizontalCenter: parent.horizontalCenter
					text: key.digit
					color: DefaultStyle.main2_800
					font.pixelSize: mainItem.keySize * 0.35
					font.weight: Font.Medium
				}
				Text {
					anchors.horizontalCenter: parent.horizontalCenter
					visible: key.letters.length > 0
					text: key.letters
					width: implicitWidth
					wrapMode: Text.NoWrap
					elide: Text.ElideNone
					color: DefaultStyle.keypad_text_muted
					font.pixelSize: mainItem.keySize * 0.125
					font.weight: Font.DemiBold
					font.letterSpacing: 1.6
				}
			}
		}
		onClicked: mainItem.press(digit)
	}

	component BottomAction: Button {
		id: action
		property string label
		property string iconUrl
		property bool active: false
		Layout.fillWidth: true
		Layout.preferredWidth: 1
		Layout.fillHeight: true
		Accessible.name: label
		Accessible.checkable: true
		Accessible.checked: active
		background: Rectangle {
			color: action.keyboardFocus || action.hovered ? "#1A2997FF" : "transparent"
			radius: 12 * mainItem.u
		}
		contentItem: Item {
		ColumnLayout {
			anchors.centerIn: parent
			spacing: 6 * mainItem.u
			EffectImage {
				Layout.alignment: Qt.AlignHCenter
				Layout.preferredWidth: 22 * mainItem.u
				Layout.preferredHeight: 22 * mainItem.u
				imageSource: action.iconUrl
				colorizationColor: action.active ? DefaultStyle.telrei_blue : DefaultStyle.keypad_icon
			}
			Text {
				Layout.alignment: Qt.AlignHCenter
				text: action.label
				color: action.active ? DefaultStyle.info_500_main : DefaultStyle.keypad_icon
				font.pixelSize: 13 * mainItem.u
				font.weight: action.active ? Font.DemiBold : Font.Normal
			}
		}
		}
	}

	ColumnLayout {
		anchors.fill: parent
		anchors.topMargin: 28 * mainItem.u
		spacing: 0
		Control.TextField {
			id: number
			focus: true
			Layout.fillWidth: true
			Layout.leftMargin: 26 * mainItem.u
			Layout.rightMargin: 26 * mainItem.u
			Layout.preferredHeight: 46 * mainItem.u
			horizontalAlignment: TextInput.AlignHCenter
			verticalAlignment: TextInput.AlignVCenter
			background: Item {}
			padding: 0
			color: DefaultStyle.main2_800
			selectionColor: DefaultStyle.telrei_blue
			selectedTextColor: "white"
			Text {
				anchors.centerIn: parent
				visible: number.text.length === 0
				text: qsTr("Enter a number")
				color: DefaultStyle.main2_400
				font: number.font
			}
			selectByMouse: true
			font {
				family: DefaultStyle.headingFont
				weight: Font.Bold
				pixelSize: (text.length === 0 ? 22 : text.length <= 14 ? 31 : text.length <= 18 ? 25 : 19) * mainItem.u
			}
			Accessible.name: qsTr("Enter a number")
			onAccepted: mainItem.call()
		}
		SignalSweep {
			Layout.alignment: Qt.AlignHCenter
			Layout.topMargin: 2 * mainItem.u
			Layout.preferredWidth: 320 * mainItem.u
			Layout.preferredHeight: 28 * mainItem.u
		}
		GridLayout {
			Layout.alignment: Qt.AlignHCenter
			Layout.topMargin: 14 * mainItem.u
			columns: 3
			columnSpacing: 28 * mainItem.u
			rowSpacing: 15 * mainItem.u
			Key { digit: "1" }
			Key { digit: "2"; letters: "ABC" }
			Key { digit: "3"; letters: "DEF" }
			Key { digit: "4"; letters: "GHI" }
			Key { digit: "5"; letters: "JKL" }
			Key { digit: "6"; letters: "MNO" }
			Key { digit: "7"; letters: "PQRS" }
			Key { digit: "8"; letters: "TUV" }
			Key { digit: "9"; letters: "WXYZ" }
			Key { digit: "*" }
			Key {
				digit: "0"
				letters: "+"
				onPressAndHold: mainItem.press("+")
			}
			Key { digit: "#" }
		}
		RowLayout {
			Layout.alignment: Qt.AlignHCenter
			Layout.topMargin: 18 * mainItem.u
			spacing: 28 * mainItem.u
			Item {
				Layout.preferredWidth: mainItem.keySize
				Layout.preferredHeight: mainItem.keySize
				Voicemail {
					id: voicemail
					anchors.centerIn: parent
					Repeater {
						model: mainItem.accountProxy
						delegate: Item {
							Connections {
								target: modelData ? modelData.core : null
								function onShowMwiChanged() { voicemail.updateCumulatedMwi() }
								function onVoicemailAddressChanged() { voicemail.updateCumulatedMwi() }
							}
						}
					}
					function updateCumulatedMwi() {
						var count = 0
						var showMwi = false
						for (var i = 0; mainItem.accountProxy && i < mainItem.accountProxy.count; i++) {
							var core = mainItem.accountProxy.getAt(i).core
							count += core.voicemailCount
							showMwi = showMwi || core.showMwi
						}
						voicemail.showMwi = showMwi
						voicemail.voicemailCount = count
					}
					Component.onCompleted: updateCumulatedMwi()
					// *97 is the Telrei voicemail when the account has no voicemail address of its own
					onClicked: {
						var address = mainItem.accountProxy?.defaultAccount?.core?.voicemailAddress || ""
						UtilsCpp.createCall(address.length > 0 ? address : "*97")
					}
				}
			}
			Item {
				Layout.preferredWidth: mainItem.keySize
				Layout.preferredHeight: mainItem.keySize
				RectangularShadow {
					anchors.fill: parent
					radius: width / 2
					blur: 34 * mainItem.u
					color: "#992997FF"
				}
				Button {
					id: callButton
					objectName: "keypadCallButton"
					anchors.fill: parent
					radius: width / 2
					Accessible.name: qsTr("contact_call_action")
					background: Rectangle {
						radius: width / 2
						gradient: Gradient {
							GradientStop { position: 0; color: callButton.pressed ? "#2997FF" : "#4FB0FF" }
							GradientStop { position: 1; color: "#1677E0" }
						}
						border.color: "white"
						border.width: callButton.keyboardFocus ? 2 : 0
					}
					contentItem: Item {
						EffectImage {
							anchors.centerIn: parent
							width: mainItem.keySize * 0.42
							height: width
							imageSource: AppIcons.phone
							colorizationColor: DefaultStyle.grey_0
						}
					}
					onClicked: mainItem.call()
				}
			}
			Item {
				Layout.preferredWidth: mainItem.keySize
				Layout.preferredHeight: mainItem.keySize
				Button {
					id: backspace
					anchors.centerIn: parent
					width: 46 * mainItem.u
					height: width
					style: ButtonStyle.noBackground
					icon.source: AppIcons.backspaceFill
					icon.width: 27 * mainItem.u
					icon.height: 27 * mainItem.u
					contentImageColor: number.text.length > 0 ? DefaultStyle.keypad_icon : DefaultStyle.keypad_icon_disabled
					Accessible.name: qsTr("Delete")
					onClicked: {
						if (number.selectedText.length > 0) number.remove(number.selectionStart, number.selectionEnd)
						else if (number.cursorPosition > 0) number.remove(number.cursorPosition - 1, number.cursorPosition)
					}
					onPressAndHold: number.text = ""
				}
			}
		}
		Item { Layout.fillHeight: true }
		Rectangle {
			Layout.fillWidth: true
			Layout.leftMargin: 1
			Layout.rightMargin: 1
			Layout.preferredHeight: 1
			color: DefaultStyle.line
		}
		RowLayout {
			Layout.fillWidth: true
			Layout.fillHeight: false
			Layout.preferredHeight: 74 * mainItem.u
			Layout.maximumHeight: 74 * mainItem.u
			Layout.leftMargin: 10 * mainItem.u
			Layout.rightMargin: 10 * mainItem.u
			spacing: 4 * mainItem.u
			BottomAction {
				label: qsTr("Do not disturb")
				iconUrl: AppIcons.bellDnd
				active: SettingsCpp.dnd
				onClicked: SettingsCpp.dnd = !SettingsCpp.dnd
			}
			BottomAction {
				visible: !SettingsCpp.disableCallRecordings
				label: qsTr("Recordings")
				iconUrl: AppIcons.waveform
				onClicked: mainItem.recordingsRequested()
			}
			BottomAction {
				visible: !SettingsCpp.disableCallRecordings
				label: qsTr("Record calls")
				iconUrl: AppIcons.recordFill
				active: SettingsCpp.automaticallyRecordCallsEnabled
				onClicked: {
					SettingsCpp.automaticallyRecordCallsEnabled = !SettingsCpp.automaticallyRecordCallsEnabled
					SettingsCpp.save()
				}
			}
		}
	}
}
