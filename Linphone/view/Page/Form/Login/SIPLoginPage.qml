import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import QtQuick.Controls.Basic as Control
import Linphone
import ConstantsCpp
import SettingsCpp
import 'qrc:/qt/qml/Linphone/view/Style/buttonStyle.js' as ButtonStyle

// Telrei sign in: signal lines on navy, the logo and tagline on the left, the sign in card on the right.
// Everything is drawn for a 1240 x 790 window and scaled by "s".
FocusScope {
	id: mainItem
	signal goBack()
	signal goToRegister()
	property bool showBackButton: false
	readonly property real s: Math.max(0.7, Math.min(1.3, Math.min(width / 1240, height / 790)))

	readonly property color navy: "#0A1C40"
	readonly property color blue: "#2997FF"
	readonly property color line: "#3A62A8"
	readonly property color softText: "#A9BFE2"
	readonly property color errorColor: "#FF8A8A"

	function transportValue() {
		switch (SettingsCpp.assistantThirdPartySipAccountTransport.toUpperCase()) {
			case "TCP": return LinphoneEnums.TransportType.Tcp
			case "UDP": return LinphoneEnums.TransportType.Udp
			case "DTLS": return LinphoneEnums.TransportType.Dtls
			default: return LinphoneEnums.TransportType.Tls
		}
	}

	component SigninField: ColumnLayout {
		id: field
		property string label
		property alias input: input
		property alias text: input.text
		property alias errorMessage: fieldError.text
		property bool forceError: false
		Layout.fillWidth: true
		spacing: 8 * mainItem.s
		RowLayout {
			Layout.fillWidth: true
			Text {
				text: field.label
				color: mainItem.softText
				font.pixelSize: 13.5 * mainItem.s
				Accessible.ignored: true
			}
			TemporaryText {
				id: fieldError
				Layout.fillWidth: true
				horizontalAlignment: Text.AlignRight
				color: mainItem.errorColor
				font.pixelSize: 12.5 * mainItem.s
				maximumLineCount: 1
			}
		}
		TextField {
			id: input
			Layout.fillWidth: true
			Layout.preferredHeight: 48 * mainItem.s
			leftPadding: 16 * mainItem.s
			isError: fieldError.isVisible || field.forceError
			backgroundRadius: 12 * mainItem.s
			backgroundColor: "#D90A1B3F"
			backgroundBorderColor: "#2F508F"
			activeBorderColor: mainItem.blue
			keyboardFocusedBorderColor: mainItem.blue
			keyboardFocusedBorderWidth: 2
			errorBorderColor: mainItem.errorColor
			color: "#EEF4FF"
			eyeColor: mainItem.softText
			placeholderTextColor: "#7F98C4"
			selectionColor: mainItem.blue
			selectedTextColor: "white"
			font.pixelSize: 16 * mainItem.s
			accessibleName: qsTr("mandatory_field_accessible_name").arg(field.label)
			accessibleError: fieldError.text
			onEnterPressed: connectionButton.trigger()
		}
	}

	Rectangle {
		anchors.fill: parent
		color: mainItem.navy
	}
	Image {
		anchors.fill: parent
		source: AppIcons.telreiSignalBackground
		fillMode: Image.PreserveAspectCrop
		horizontalAlignment: Image.AlignLeft
		verticalAlignment: Image.AlignBottom
		smooth: true
		mipmap: true
		Accessible.ignored: true
	}

	Button {
		id: backButton
		visible: mainItem.showBackButton
		x: 28 * mainItem.s
		y: 28 * mainItem.s
		width: 28 * mainItem.s
		height: width
		icon.width: width
		icon.height: height
		icon.source: AppIcons.leftArrow
		style: ButtonStyle.noBackground
		contentImageColor: "white"
		hoveredImageColor: mainItem.blue
		pressedImageColor: mainItem.blue
		onClicked: {
			console.debug("[SIPLoginPage] User: return")
			mainItem.goBack()
		}
		//: Return
		Accessible.name: qsTr("return_accessible_name")
	}

	// Official logo with "Your office line, right on your Mac."
	Image {
		id: brand
		source: AppIcons.telreiSigninBrand
		width: 460 * mainItem.s
		height: 360 * mainItem.s
		x: parent.width * 330 / 1240 - width / 2
		y: (parent.height - height) / 2 + 7 * mainItem.s
		smooth: true
		mipmap: true
		Accessible.role: Accessible.Graphic
		Accessible.name: applicationName + ". Your office line, right on your Mac."
	}

	RectangularShadow {
		anchors.fill: card
		radius: card.radius
		offset.y: 24 * mainItem.s
		blur: 60 * mainItem.s
		color: "#99030A1C"
	}
	Rectangle {
		id: card
		width: 430 * mainItem.s
		height: 528 * mainItem.s
		x: parent.width * 939 / 1240 - width / 2
		anchors.verticalCenter: parent.verticalCenter
		radius: 24 * mainItem.s
		color: "#EB0A1C40"
		border.color: mainItem.line
		border.width: 1

		ColumnLayout {
			id: form
			anchors.fill: parent
			anchors.margins: 44 * mainItem.s
			anchors.bottomMargin: 26 * mainItem.s
			spacing: 0
			Text {
				text: qsTr("Sign in")
				color: "#EAF1FC"
				font.pixelSize: 31 * mainItem.s
				font.weight: Font.DemiBold
				Accessible.role: Accessible.Heading
				Accessible.name: text
			}
			SigninField {
				id: username
				Layout.topMargin: 20 * mainItem.s
				label: qsTr("telrei_extension")
				forceError: LoginPageCpp.badIds && errorText.isVisible
				input.focus: true
				input.KeyNavigation.tab: password.input
				input.KeyNavigation.down: password.input
			}
			SigninField {
				id: password
				Layout.topMargin: 17 * mainItem.s
				label: qsTr("password")
				forceError: LoginPageCpp.badIds && errorText.isVisible
				input.hidden: true
				input.KeyNavigation.up: username.input
				input.KeyNavigation.tab: domain.input
				input.KeyNavigation.down: domain.input
			}
			SigninField {
				id: domain
				Layout.topMargin: 17 * mainItem.s
				label: qsTr("Company domain")
				input.placeholderText: "yourcompany.telrei.com"
				input.initialText: SettingsCpp.assistantThirdPartySipAccountDomain
				input.KeyNavigation.up: password.input
				input.KeyNavigation.down: connectionButton
				input.KeyNavigation.tab: connectionButton
				Connections {
					target: SettingsCpp
					function onAssistantThirdPartySipAccountDomainChanged() {
						domain.input.resetText()
					}
				}
			}
			Item {
				Layout.fillWidth: true
				Layout.fillHeight: true
				Layout.minimumHeight: 30 * mainItem.s
				TemporaryText {
					id: errorText
					anchors.fill: parent
					horizontalAlignment: Text.AlignHCenter
					verticalAlignment: Text.AlignVCenter
					color: mainItem.errorColor
					font.pixelSize: 13 * mainItem.s
					maximumLineCount: 2
					Connections {
						target: LoginPageCpp
						function onErrorMessageChanged(error) {
							errorText.setText(error)
						}
					}
				}
			}
			Item {
				Layout.fillWidth: true
				Layout.preferredHeight: 52 * mainItem.s
				RectangularShadow {
					anchors.fill: parent
					radius: height / 2
					offset.y: 10 * mainItem.s
					blur: 26 * mainItem.s
					color: "#592997FF"
				}
				Button {
					id: connectionButton
					anchors.fill: parent
					color: mainItem.blue
					hoveredColor: "#4AA8FF"
					pressedColor: "#1677E0"
					keyboardFocusedBorderColor: "white"
					keyboardFocusedBorderWidth: 2
					disabledFilterColor: mainItem.navy
					Accessible.name: qsTr("Sign in")
					contentItem: StackLayout {
						id: connectionButtonContent
						currentIndex: 0
						Text {
							text: qsTr("Sign in")
							horizontalAlignment: Text.AlignHCenter
							verticalAlignment: Text.AlignVCenter
							font.pixelSize: 17 * mainItem.s
							font.weight: Font.DemiBold
							color: "white"
						}
						Item {
							BusyIndicator {
								anchors.centerIn: parent
								indicatorColor: "white"
								indicatorWidth: 26 * mainItem.s
							}
						}
						Connections {
							target: LoginPageCpp
							function onRegistrationStateChanged() {
								if (LoginPageCpp.registrationState != LinphoneEnums.RegistrationState.Progress) {
									connectionButton.enabled = true
									connectionButtonContent.currentIndex = 0
								}
							}
							function onErrorMessageChanged(error) {
								if (error.length != 0) {
									connectionButton.enabled = true
									connectionButtonContent.currentIndex = 0
								}
							}
						}
					}
					function trigger() {
						if (!connectionButton.enabled) return
						username.errorMessage = ""
						password.errorMessage = ""
						domain.errorMessage = ""
						errorText.clear()
						loginDelay.restart()
					}
					onClicked: trigger()
					KeyNavigation.up: domain.input
					Timer {
						id: loginDelay
						interval: 200
						onTriggered: {
							if (username.text.length == 0 || password.text.length == 0 || domain.text.length == 0) {
								if (username.text.length == 0)
									username.errorMessage = qsTr("assistant_account_login_missing_username")
								if (password.text.length == 0)
									password.errorMessage = qsTr("assistant_account_login_missing_password")
								if (domain.text.length == 0)
									//: "Veuillez saisir un nom de domaine
									domain.errorMessage = qsTr("assistant_account_login_missing_domain")
								return
							}
							console.debug("[SIPLoginPage] User: Log in")
							// Only extension, password and domain: DNS names the server
							LoginPageCpp.login(username.text.trim(), password.text, "", domain.text.trim(),
								mainItem.transportValue(), "", "", "")
							connectionButton.enabled = false
							connectionButtonContent.currentIndex = 1
						}
					}
				}
			}
			RowLayout {
				Layout.topMargin: 20 * mainItem.s
				Layout.alignment: Qt.AlignHCenter
				spacing: 8 * mainItem.s
				EffectImage {
					Layout.preferredWidth: 16 * mainItem.s
					Layout.preferredHeight: 16 * mainItem.s
					imageSource: AppIcons.lock
					colorizationColor: mainItem.softText
				}
				Text {
					text: qsTr("Every call is encrypted")
					color: mainItem.softText
					font.pixelSize: 14 * mainItem.s
				}
			}
		}
	}
}
