import QtQuick
import QtQuick.Effects
import QtQuick.Layouts
import QtQuick.Controls.Basic as Control
import SettingsCpp
import UtilsCpp
import Linphone

AbstractSettingsMenu {
	id: mainItem
	layoutsPath: "qrc:/qt/qml/Linphone/view/Page/Layout/Settings"
    //: "Paramètres"
    titleText: qsTr("settings_title")
	showBack: false // Settings has its own line in the side menu
	families: [
        //: "Appels"
        {title: qsTr("settings_calls_title"), layout: "CallSettingsLayout", icon: AppIcons.phone, subTitle: qsTr("Sound, answering and recording")},
        {title: qsTr("settings_call_devices_title"), layout: "AudioSettingsLayout", icon: AppIcons.microphone, subTitle: qsTr("Microphone, speaker and headset")},
		//: "Transfert d'appel"
        {title: qsTr("settings_call_forward"), layout: "CallForwardSettingsLayout", icon: AppIcons.callForward, subTitle: qsTr("Send your calls somewhere else"), visible: !SettingsCpp.disableCallForward},
        //: "Conversations"
        {title: qsTr("settings_conversations_title"), layout: "ChatSettingsLayout", icon: AppIcons.chatTeardropText, subTitle: qsTr("Alerts and downloads"), visible: !SettingsCpp.disableChatFeature},
        //: "Contacts"
        {title: qsTr("settings_contacts_title"), layout: "ContactsSettingsLayout", icon: AppIcons.usersThree, subTitle: qsTr("Company directory")},
        //: "Réunions"
        {title: qsTr("settings_meetings_title"), layout: "MeetingsSettingsLayout", visible: !SettingsCpp.disableMeetingsFeature},
        //: "Affichage"
        //{title: qsTr("settings_user_interface_title"), layout: "DisplaySettingsLayout"},
        //: "Security"
        // {title: qsTr("settings_security_title"), layout: "SecuritySettingsLayout"},
        //: "Réseau"
        {title: qsTr("settings_network_title"), layout: "NetworkSettingsLayout", icon: AppIcons.shareNetwork, subTitle: qsTr("How your line connects")},
        //: "Paramètres avancés"
        {title: qsTr("settings_advanced_title"), layout: "AdvancedSettingsLayout", icon: AppIcons.settings, subTitle: qsTr("For your IT team")}
	]

	onGoBackRequested: mainItem.goBack()
	
	Component.onCompleted: {
		SettingsCpp.isSaved = true
	}
}
