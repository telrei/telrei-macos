import QtCore
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls.Basic as Control
import QtQuick.Effects

import Linphone
import UtilsCpp
import SettingsCpp
import "qrc:/qt/qml/Linphone/view/Control/Tool/Helper/utils.js" as Utils
import "qrc:/qt/qml/Linphone/view/Style/buttonStyle.js" as ButtonStyle

Item {
    id: mainItem
    property var callObj
    property var contextualMenuOpenedComponent: undefined

    signal addAccountRequest
    signal openNewCallRequest
    signal callCreated
    signal openCallHistory
    signal openNumPadRequest
    signal displayContactRequested(string contactAddress)
    signal displayChatRequested(string contactAddress)
    signal openChatRequested(ChatGui chat)
    signal createContactRequested(string name, string address)
    signal scheduleMeetingRequested(string subject, list<string> addresses)
    signal accountRemoved

    // The Phone screen (greeting, recent calls and the big keypad) is the first tab in another dress
    property bool phoneMode: true
    readonly property bool pageOpen: mainItem.contextualMenuOpenedComponent != undefined
    readonly property bool onPhone: phoneMode && !pageOpen && tabbar.currentIndex === 0
    readonly property AccountGui defaultAccount: accountProxy.defaultAccount
    readonly property var registrationState: defaultAccount?.core ? defaultAccount.core.registrationState : LinphoneEnums.RegistrationState.None
    readonly property bool online: registrationState === LinphoneEnums.RegistrationState.Ok

    function goToPhone() {
        phoneMode = true;
        if (pageOpen)
            closeContextualMenuComponent();
        Qt.callLater(function () {
            tabbar.setCurrentIndex(0);
            keypad.forceActiveFocus();
        });
    }
    function openSettings() {
        if (settingsRow.selected)
            return;
        openContextualMenuComponent(settingsPageComponent.createObject(mainItem));
    }
    function openRecordings() {
        openContextualMenuComponent(recordingsPageComponent.createObject(mainItem));
    }
    function goToNewCall() {
        goToPhone();
    }
    function goToCallHistory() {
        phoneMode = false;
        tabbar.currentIndex = 0;
        mainItem.openCallHistory();
    }
    function displayContactPage(contactAddress) {
        tabbar.currentIndex = 1;
        mainItem.displayContactRequested(contactAddress);
    }
    function displayChatPage(contactAddress) {
        tabbar.currentIndex = 2;
        mainItem.displayChatRequested(contactAddress);
    }
    function openChat(chat) {
        tabbar.currentIndex = 2;
        mainItem.openChatRequested(chat);
    }
    function createContact(name, address) {
        tabbar.currentIndex = 1;
        mainItem.createContactRequested(name, address);
    }
    function scheduleMeeting(subject, addresses) {
        tabbar.currentIndex = 3;
        mainItem.scheduleMeetingRequested(subject, addresses);
    }

    function openContextualMenuComponent(component) {
        if (mainItem.contextualMenuOpenedComponent && mainItem.contextualMenuOpenedComponent != component) {
            mainStackView.pop();
            if (mainItem.contextualMenuOpenedComponent) {
                mainItem.contextualMenuOpenedComponent.destroy();
            }
            mainItem.contextualMenuOpenedComponent = undefined;
        }
        if (!mainItem.contextualMenuOpenedComponent) {
            mainStackView.push(component);
            mainItem.contextualMenuOpenedComponent = component;
        }
        settingsMenuButton.popup.close();
    }

    function finishCloseContextualMenuComponent(restoreFocus) {
        mainStackView.pop();
        if (mainItem.contextualMenuOpenedComponent)
            mainItem.contextualMenuOpenedComponent.destroy();
        mainItem.contextualMenuOpenedComponent = undefined;
        if (restoreFocus) {
            var target = mainItem.nextItemInFocusChain();
            if (target)
                target.forceActiveFocus(FocusNavigator.doesLastFocusWasKeyboard() ? Qt.TabFocusReason : Qt.OtherFocusReason);
        }
    }

    function closeContextualMenuComponent(restoreFocus = false) {
        if (!SettingsCpp.isSaved) {
                           //: Modifications non enregistrées
        UtilsCpp.getMainWindow().showConfirmationLambdaPopup(qsTr("contact_editor_popup_abort_confirmation_title"),
            //: Vous avez des modifications non enregistrées. Si vous quittez cette page, vos changements seront perdus. Voulez-vous enregistrer vos modifications avant de continuer ?
            qsTr("contact_editor_popup_abort_confirmation_message"),
				"",
			function (confirmed) {
				if (confirmed) {
					SettingsCpp.save()
				} else {
					SettingsCpp.undo()
				}
				finishCloseContextualMenuComponent(restoreFocus);
                //: "Ne pas enregistrer"
            }, qsTr("contact_editor_dialog_abort_confirmation_do_not_save"),
            //: "Enregistrer"
            qsTr("contact_editor_dialog_abort_confirmation_save")
		)
	    } else {
            finishCloseContextualMenuComponent(restoreFocus);
        }
    }

    function openAccountSettings(account) {
        var page = accountSettingsPageComponent.createObject(parent, {
            "account": account
        });
        openContextualMenuComponent(page);
    }

    readonly property alias accounts: accountProxy
    AccountProxy {
        id: accountProxy
        onDefaultAccountChanged: if (tabbar.currentIndex === 0 && defaultAccount)
            defaultAccount.core?.lResetMissedCalls()
    }

    CallProxy {
        id: callsModel
        sourceModel: AppCpp.calls
    }

    component MenuRow: Button {
        id: menuRow
        property bool selected: false
        property string label
        property string iconUrl
        Accessible.name: label
        height: Utils.getSizeWithScreenRatio(46)
        background: Rectangle {
            radius: Utils.getSizeWithScreenRatio(12)
            gradient: Gradient {
                orientation: Gradient.Horizontal
                GradientStop { position: 0; color: menuRow.selected ? "#1A5FC9" : menuRow.hovered ? "#1D2997FF" : "transparent" }
                GradientStop { position: 1; color: menuRow.selected ? "#2997FF" : menuRow.hovered ? "#1D2997FF" : "transparent" }
            }
            border.color: "white"
            border.width: menuRow.keyboardFocus ? Utils.getSizeWithScreenRatio(2) : 0
        }
        contentItem: RowLayout {
            spacing: Utils.getSizeWithScreenRatio(13)
            EffectImage {
                Layout.leftMargin: Utils.getSizeWithScreenRatio(10)
                Layout.preferredWidth: Utils.getSizeWithScreenRatio(21)
                Layout.preferredHeight: Utils.getSizeWithScreenRatio(21)
                imageSource: menuRow.iconUrl
                colorizationColor: menuRow.selected ? DefaultStyle.grey_0 : DefaultStyle.keypad_icon
            }
            Text {
                Layout.fillWidth: true
                text: menuRow.label
                color: menuRow.selected ? DefaultStyle.grey_0 : DefaultStyle.keypad_icon
                font.pixelSize: Utils.getSizeWithScreenRatio(15.5)
                font.weight: Font.Medium
                maximumLineCount: 1
            }
        }
    }

    Item {
        anchors.fill: parent

        SignalBackground { anchors.fill: parent }

        Popup {
            id: currentCallNotif
            background: Item {}
            closePolicy: Control.Popup.NoAutoClose
            visible: currentCall && currentCall?.core?.state != LinphoneEnums.CallState.Idle && currentCall?.core?.state != LinphoneEnums.CallState.IncomingReceived && currentCall?.core?.state != LinphoneEnums.CallState.PushIncomingReceived
            x: mainItem.width / 2 - width / 2
            y: contentItem.height / 2
            property var currentCall: callsModel.currentCall ? callsModel.currentCall : null
            property string remoteName: currentCall ? currentCall?.core?.remoteName : ""
            contentItem: MediumButton {
                style: ButtonStyle.toast
                text: currentCallNotif.currentCall
                      ? currentCallNotif.currentCall?.core?.conference
                        ? qsTr("main_ongoing_meeting_banner").arg(currentCallNotif.currentCall?.core?.conference.core.subject)
                        : qsTr("main_ongoing_call_banner").arg(currentCallNotif.remoteName)
                      : qsTr("main_ongoing_call_banner_no_name")
                onClicked: {
                    var callsWindow = UtilsCpp.getOrCreateCallsWindow(currentCallNotif.currentCall);
                    UtilsCpp.smartShowWindow(callsWindow);
                }
            }
        }

        RowLayout {
            anchors.fill: parent
            spacing: 0

            Rectangle {
                id: sideMenu
                Layout.fillHeight: true
                Layout.preferredWidth: Utils.getSizeWithScreenRatio(236)
                color: "#B806122A"
                Rectangle {
                    anchors.right: parent.right
                    width: 1
                    height: parent.height
                    color: DefaultStyle.line
                }
                ColumnLayout {
                    anchors.fill: parent
                    anchors.leftMargin: Utils.getSizeWithScreenRatio(14)
                    anchors.rightMargin: Utils.getSizeWithScreenRatio(14)
                    anchors.topMargin: Utils.getSizeWithScreenRatio(30)
                    spacing: Utils.getSizeWithScreenRatio(5)
                    TelreiLogo {
                        onDark: true
                        Layout.leftMargin: Utils.getSizeWithScreenRatio(10)
                        Layout.bottomMargin: Utils.getSizeWithScreenRatio(26)
                        logoHeight: Utils.getSizeWithScreenRatio(67)
                    }
                    MenuRow {
                        id: phoneRow
                        objectName: "phoneRow"
                        Layout.fillWidth: true
                        Layout.preferredHeight: height
                        label: qsTr("Phone")
                        iconUrl: AppIcons.phone
                        selected: mainItem.onPhone
                        onClicked: mainItem.goToPhone()
                    }
            VerticalTabBar {
                id: tabbar
                Layout.fillWidth: true
                Layout.preferredHeight: Utils.getSizeWithScreenRatio(51) * visibleCount
                dimmed: mainItem.phoneMode
                onTabClicked: index => { if (index === 0) mainItem.phoneMode = false }
                defaultAccount: accountProxy.defaultAccount
                currentIndex: 0
                onCountChanged: if (currentIndex >= count) currentIndex = 0
                Binding on currentIndex {
                    when: mainItem.contextualMenuOpenedComponent != undefined
                    value: -1
                }
                model: [
                    {
                        "icon": AppIcons.clock,
                        "selectedIcon": AppIcons.clock,
                        //: "Appels"
                        "label": qsTr("bottom_navigation_calls_label")
                    },
                    {
                        "icon": AppIcons.usersThree,
                        "selectedIcon": AppIcons.usersThree,
                        //: "Contacts"
                        "label": qsTr("bottom_navigation_contacts_label")
                    },
                    {
                        "icon": AppIcons.chatTeardropText,
                        "selectedIcon": AppIcons.chatTeardropTextSelected,
                        //: "Conversations"
                        "label": qsTr("bottom_navigation_conversations_label"),
                        "visible": !SettingsCpp.disableChatFeature
                    },
                    {
                        "icon": AppIcons.videoconference,
                        "selectedIcon": AppIcons.videoconferenceSelected,
                        //: "Réunions"
                        "label": qsTr("bottom_navigation_meetings_label"),
                        "visible": !SettingsCpp.disableMeetingsFeature
                    }
                ]
                onCurrentIndexChanged: {
                    if (currentIndex === -1 || currentIndex >= tabbar.visibleCount)
                        return;
                    if (currentIndex === 0 && accountProxy.defaultAccount)
                        accountProxy.defaultAccount.core?.lResetMissedCalls();
                    if (mainItem.contextualMenuOpenedComponent) {
                        closeContextualMenuComponent();
                    }
                }
                Keys.onPressed: event => {
                    if (event.key == Qt.Key_Right) {
                        mainStackView.currentItem.forceActiveFocus();
                    }
                }
                
                Component.onCompleted: {
                    if (SettingsCpp.shortcutCount > 0) {
                        var shortcuts = SettingsCpp.shortcuts;
                        shortcuts.forEach(shortcut => {
                            model.push({
                                "icon": shortcut.icon,
                                "selectedIcon": shortcut.icon,
                                "label": shortcut.name,
                                "colored": true,
                                "link": shortcut.link
                            });
                        });
                    }
                    initButtons();
                    currentIndex = SettingsCpp.getLastActiveTabIndex();
                    tabbar.updateVisibleCount()
                    if (currentIndex === -1 || currentIndex >= tabbar.visibleCount)
                        currentIndex = 0;
                }
            }
                    MenuRow {
                        id: settingsRow
                        objectName: "settingsRow"
                        visible: !SettingsCpp.hideSettings
                        Layout.fillWidth: true
                        Layout.preferredHeight: height
                        label: qsTr("settings_title")
                        iconUrl: AppIcons.settings
                        selected: mainItem.pageOpen && mainItem.contextualMenuOpenedComponent.objectName === "settingsPage"
                        onClicked: mainItem.openSettings()
                    }
                    Item { Layout.fillHeight: true }
                    Rectangle {
                        Layout.fillWidth: true
                        Layout.leftMargin: Utils.getSizeWithScreenRatio(-14)
                        Layout.rightMargin: Utils.getSizeWithScreenRatio(-14)
                        Layout.preferredHeight: 1
                        color: DefaultStyle.line
                    }
                    RowLayout {
                        Layout.fillWidth: true
                        Layout.topMargin: Utils.getSizeWithScreenRatio(2)
                        Layout.bottomMargin: Utils.getSizeWithScreenRatio(8)
                        spacing: Utils.getSizeWithScreenRatio(2)
                        PopupButton {
                            id: avatarButton
                            Layout.fillWidth: true
                            Layout.preferredHeight: Utils.getSizeWithScreenRatio(40)
                            popup.topPadding: Utils.getSizeWithScreenRatio(23)
                            popup.bottomPadding: Utils.getSizeWithScreenRatio(23)
                            popup.leftPadding: Utils.getSizeWithScreenRatio(24)
                            popup.rightPadding: Utils.getSizeWithScreenRatio(24)
                            //: "Account list"
                            popUpTitle: qsTr("account_list_accessible_name")
                            isMenu: false
                            background: Rectangle {
                                radius: Utils.getSizeWithScreenRatio(12)
                                color: avatarButton.hovered || avatarButton.keyboardFocus ? "#1D2997FF" : "transparent"
                            }
                            contentItem: RowLayout {
                                spacing: Utils.getSizeWithScreenRatio(9)
                                Rectangle {
                                    id: statusDot
                                    Layout.leftMargin: Utils.getSizeWithScreenRatio(8)
                                    Layout.preferredWidth: Utils.getSizeWithScreenRatio(9)
                                    Layout.preferredHeight: Utils.getSizeWithScreenRatio(9)
                                    radius: width / 2
                                    color: !mainItem.online ? (mainItem.registrationState === LinphoneEnums.RegistrationState.Progress ? "#F0B429" : DefaultStyle.danger_500_main) : SettingsCpp.dnd ? DefaultStyle.danger_500_main : "#35D07F"
                                }
                                Text {
                                    Layout.fillWidth: true
                                    maximumLineCount: 1
                                    text: !mainItem.online ? (mainItem.registrationState === LinphoneEnums.RegistrationState.Progress ? qsTr("Connecting") : qsTr("Offline")) : SettingsCpp.dnd ? qsTr("Do not disturb") : qsTr("Online")
                                    color: DefaultStyle.keypad_icon
                                    font.pixelSize: Utils.getSizeWithScreenRatio(13.5)
                                }
                                Text {
                                    property string extension: mainItem.defaultAccount?.core ? UtilsCpp.getUsername(mainItem.defaultAccount.core.identityAddress) : ""
                                    visible: extension.length > 0
                                    text: extension.length <= 6 ? qsTr("Ext. %1").arg(extension) : extension
                                    maximumLineCount: 1
                                    color: DefaultStyle.grey_0
                                    font.pixelSize: Utils.getSizeWithScreenRatio(13.5)
                                    font.weight: Font.DemiBold
                                }
                            }
                            popup.contentItem: AccountListView {
                                id: accounts
                                popupId: avatarButton
                                onAddAccountRequest: mainItem.addAccountRequest()
                                onEditAccount: function (account) {
                                    avatarButton.popup.close();
                                    openAccountSettings(account);
                                }
                                getPreviousItem: avatarButton.getPreviousItem
                                getNextItem: avatarButton.getNextItem
                            }
                        }
                        PopupButton {
                            id: settingsMenuButton
                            contentImageColor: DefaultStyle.keypad_icon
                            objectName: "mainOptionsButton"
                            icon.width: Utils.getSizeWithScreenRatio(24)
                            icon.height: Utils.getSizeWithScreenRatio(24)
                            popup.width: Utils.getSizeWithScreenRatio(271)
                            popup.padding: Utils.getSizeWithScreenRatio(14)
                            //: "Application options"
                            popUpTitle: qsTr("application_options_accessible_name")
                            popup.Accessible.role: Accessible.PopupMenu
                            popup.contentItem: FocusScope {
                                id: popupFocus
                                implicitHeight: settingsButtons.implicitHeight
                                implicitWidth: settingsButtons.implicitWidth
                                Keys.onPressed: event => {
                                    if (event.key == Qt.Key_Left || event.key == Qt.Key_Escape) {
                                        settingsMenuButton.popup.close();
                                        event.accepted = true;
                                    }
                                }

                                ColumnLayout {
                                    id: settingsButtons
                                    spacing: Utils.getSizeWithScreenRatio(16)
                                    anchors.fill: parent

                                    IconLabelButton {
                                        id: accountButton
                                        Layout.fillWidth: true
                                        visible: !SettingsCpp.hideAccountSettings
                                        icon.width: Utils.getSizeWithScreenRatio(32)
                                        icon.height: Utils.getSizeWithScreenRatio(32)

                                        //: Mon compte
                                        text: qsTr("drawer_menu_manage_account")
                                        icon.source: AppIcons.manageProfile
                                        onClicked: openAccountSettings(accountProxy.defaultAccount ? accountProxy.defaultAccount : accountProxy.firstAccount())
                                        KeyNavigation.up: visibleChildren.length != 0 ? settingsMenuButton.getPreviousItem(0) : null
                                        KeyNavigation.down: visibleChildren.length != 0 ? settingsMenuButton.getNextItem(0) : null
                                    }
                                    IconLabelButton {
                                        id: dndButton
                                        Layout.fillWidth: true
                                        icon.width: Utils.getSizeWithScreenRatio(32)
                                        icon.height: Utils.getSizeWithScreenRatio(32)
                                        text: SettingsCpp.dnd ? qsTr("contact_presence_status_disable_do_not_disturb") :
                                        //: "Activer ne pas déranger"
                                        qsTr("contact_presence_status_enable_do_not_disturb")
                                        icon.source: AppIcons.bellDnd
                                        onClicked: {
                                            settingsMenuButton.popup.close();
                                            SettingsCpp.dnd = !SettingsCpp.dnd;
                                        }
                                        KeyNavigation.up: visibleChildren.length != 0 ? settingsMenuButton.getPreviousItem(1) : null
                                        KeyNavigation.down: visibleChildren.length != 0 ? settingsMenuButton.getNextItem(1) : null
                                    }
                                    IconLabelButton {
                                        id: settingsButton
                                        Layout.fillWidth: true
                                        visible: !SettingsCpp.hideSettings
                                        icon.width: Utils.getSizeWithScreenRatio(32)
                                        icon.height: Utils.getSizeWithScreenRatio(32)
                                        text: qsTr("settings_title")
                                        icon.source: AppIcons.settings
                                        onClicked: {
                                            settingsMenuButton.popup.close();
                                            mainItem.openSettings();
                                        }
                                        KeyNavigation.up: visibleChildren.length != 0 ? settingsMenuButton.getPreviousItem(2) : null
                                        KeyNavigation.down: visibleChildren.length != 0 ? settingsMenuButton.getNextItem(2) : null
                                    }
                                    // FileDialog {
                                    //     id: fileDialog
                                    //     folder: UtilsCpp.getCaptureDirpaths()
                                    // }
                                    IconLabelButton {
                                        id: recordsButton
                                        Layout.fillWidth: true
                                        visible: !SettingsCpp.disableCallRecordings
                                        icon.width: Utils.getSizeWithScreenRatio(32)
                                        icon.height: Utils.getSizeWithScreenRatio(32)
                                        //: "Enregistrements"
                                        text: qsTr("recordings_title")
                                        icon.source: AppIcons.recordFill
                                        onClicked: {
                                            settingsMenuButton.popup.close()
                                            var page = recordingsPageComponent.createObject(parent);
                                            openContextualMenuComponent(page)

                                        }
                                        KeyNavigation.up: visibleChildren.length != 0 ? settingsMenuButton.getPreviousItem(3) : null
                                        KeyNavigation.down: visibleChildren.length != 0 ? settingsMenuButton.getNextItem(3) : null
                                    }
                                    IconLabelButton {
                                        id: helpButton
                                        Layout.fillWidth: true
                                        icon.width: Utils.getSizeWithScreenRatio(32)
                                        icon.height: Utils.getSizeWithScreenRatio(32)
                                        //: "Aide"
                                        text: qsTr("help_title")
                                        icon.source: AppIcons.question
                                        onClicked: {
                                            var page = helpPageComponent.createObject(parent);
                                            openContextualMenuComponent(page)
                                        }
                                        KeyNavigation.up: visibleChildren.length != 0 ? settingsMenuButton.getPreviousItem(4) : null
                                        KeyNavigation.down: visibleChildren.length != 0 ? settingsMenuButton.getNextItem(4) : null
                                    }
                                    IconLabelButton {
                                        id: quitButton
                                        Layout.fillWidth: true
                                        icon.width: Utils.getSizeWithScreenRatio(32)
                                        icon.height: Utils.getSizeWithScreenRatio(32)
                                        //: "Quitter l'application"
                                        text: qsTr("help_quit_title")
                                        icon.source: AppIcons.power
                                        onClicked: {
                                            settingsMenuButton.popup.close();
                                            //: "Quitter %1 ?"
                                            UtilsCpp.getMainWindow().showConfirmationLambdaPopup("", qsTr("quit_app_question").arg(applicationName), "", function (confirmed) {
                                                if (confirmed) {
                                                    console.info("Exiting App from Top Menu");
                                                    Qt.quit();
                                                }
                                            });
                                        }
                                        KeyNavigation.up: visibleChildren.length != 0 ? settingsMenuButton.getPreviousItem(5) : null
                                        KeyNavigation.down: visibleChildren.length != 0 ? settingsMenuButton.getNextItem(5) : null
                                    }
                                    Rectangle {
                                        Layout.fillWidth: true
                                        Layout.preferredHeight: Utils.getSizeWithScreenRatio(1)
                                        visible: addAccountButton.visible
                                        color: DefaultStyle.main2_400
                                    }
                                    IconLabelButton {
                                        id: addAccountButton
                                        Layout.fillWidth: true
                                        visible: SettingsCpp.maxAccount == 0 || SettingsCpp.maxAccount > accountProxy.count
                                        icon.width: Utils.getSizeWithScreenRatio(32)
                                        icon.height: Utils.getSizeWithScreenRatio(32)
                                        //: "Ajouter un compte"
                                        text: qsTr("drawer_menu_add_account")
                                        icon.source: AppIcons.plusCircle
                                        onClicked: mainItem.addAccountRequest()
                                        KeyNavigation.up: visibleChildren.length != 0 ? settingsMenuButton.getPreviousItem(7) : null
                                        KeyNavigation.down: visibleChildren.length != 0 ? settingsMenuButton.getNextItem(7) : null
                                    }
                                }
                            }

                            MouseArea {
                                z: parent.z + 1
                                anchors.fill: parent
                                acceptedButtons: Qt.RightButton
                                onPressAndHold: (mouse) => {
                                    debugPopup.open()
                                }
                                PopupButton {
                                    id: debugPopup
                                    visible: false
                                    popup.contentItem: Button {
                                        text: "debug: force crash"
                                        onClicked: UtilsCpp.forceCrash()
                                    }
                                }
                            }
                        }
                    }
                }
            }
            ColumnLayout {
                spacing: 0

                ColumnLayout {
                    visible: mainItem.onPhone
                    Layout.topMargin: Utils.getSizeWithScreenRatio(26)
                    Layout.leftMargin: Utils.getSizeWithScreenRatio(28)
                    Layout.rightMargin: Utils.getSizeWithScreenRatio(28)
                    spacing: Utils.getSizeWithScreenRatio(4)
                    RowLayout {
                        spacing: Utils.getSizeWithScreenRatio(8)
                        Text {
                            id: greeting
                            property int hour: new Date().getHours()
                            property string firstName: {
                                var name = mainItem.defaultAccount?.core ? mainItem.defaultAccount.core.displayName.trim() : ""
                                return /^[+0-9]/.test(name) ? "" : name.split(" ")[0]
                            }
                            Accessible.role: Accessible.Heading
                            text: (hour < 12 ? qsTr("Good morning") : hour < 17 ? qsTr("Good afternoon") : qsTr("Good evening")) + (firstName.length > 0 ? "," : "")
                            color: DefaultStyle.main2_800
                            font.family: DefaultStyle.headingFont
                            font.weight: Font.Bold
                            font.pixelSize: Utils.getSizeWithScreenRatio(29)
                            Timer {
                                interval: 60000
                                repeat: true
                                running: greeting.visible
                                triggeredOnStart: true
                                onTriggered: greeting.hour = new Date().getHours()
                            }
                        }
                        Text {
                            Layout.fillWidth: true
                            visible: greeting.firstName.length > 0
                            text: greeting.firstName
                            maximumLineCount: 1
                            color: DefaultStyle.info_500_main
                            font: greeting.font
                        }
                    }
                    RowLayout {
                        spacing: Utils.getSizeWithScreenRatio(8)
                        EffectImage {
                            Layout.preferredWidth: Utils.getSizeWithScreenRatio(16)
                            Layout.preferredHeight: Utils.getSizeWithScreenRatio(16)
                            imageSource: AppIcons.lock
                            colorizationColor: DefaultStyle.main2_500_main
                        }
                        Text {
                            Layout.fillWidth: true
                            text: mainItem.online
                                ? (SettingsCpp.mediaEncryptionMandatory ? qsTr("Your line is ready and encrypted") : qsTr("Your line is ready"))
                                : mainItem.registrationState === LinphoneEnums.RegistrationState.Progress ? qsTr("Connecting your line") : qsTr("Your line is offline")
                            color: DefaultStyle.main2_500_main
                            font.pixelSize: Utils.getSizeWithScreenRatio(14.5)
                        }
                    }
                }
                RowLayout {
                    id: topRow
                    visible: mainItem.onPhone
                    Layout.preferredHeight: Utils.getSizeWithScreenRatio(50)
                    Layout.topMargin: Utils.getSizeWithScreenRatio(18)
                    Layout.leftMargin: Utils.getSizeWithScreenRatio(28)
                    Layout.rightMargin: Utils.getSizeWithScreenRatio(28)
                    spacing: Utils.getSizeWithScreenRatio(20)
                    SearchBar {
                        id: magicSearchBar
                        Layout.fillWidth: true
                        //: "Rechercher un contact, appeler %1"
                        placeholderText: qsTr("Search a name or number")
                        focusedBorderColor: DefaultStyle.main1_500_main
                        
                        Connections {
                            target: mainItem
                            function onCallCreated() {
                                magicSearchBar.focus = false;
                                magicSearchBar.clearText();
                            }
                        }
                        
                        onTextChanged: {
                            if (text.length != 0)
                                listPopup.open();
                            else
                                listPopup.close();
                        }
                        KeyNavigation.down: contactList //contactLoader.item?.count > 0 || !contactLoader.item?.footerItem? contactLoader.item : contactLoader.item?.footerItem
                        KeyNavigation.up: contactList //contactLoader.item?.footerItem ? contactLoader.item?.footerItem : contactLoader.item
                        Keys.onPressed: (event) => {
                            event.accepted = false
                            var firstContact = contactList.getFirstContact()
                            if (event.key === Qt.Key_Enter || event.key === Qt.Key_Return && firstContact.searchResultItem) {
                                console.log("Enter pressed from magic search bar, calling", firstContact.searchResultItem.core.defaultAddress)
                                mainWindow.startCallWithContact(firstContact.searchResultItem, false)
                            }
                        }
                        Popup {
                            id: listPopup
                            width: magicSearchBar.width
                            property real maxHeight: Utils.getSizeWithScreenRatio(400)
                            property bool displayScrollbar: contactList.height > maxHeight
                            height: Math.min(contactList.contentHeight, maxHeight) + topPadding + bottomPadding
                            y: magicSearchBar.height
                            //                            closePolicy: Popup.CloseOnEscape
                            topPadding: Utils.getSizeWithScreenRatio(20)
                            bottomPadding: Utils.getSizeWithScreenRatio(contactList.haveContacts ? 20 : 10)
                            rightPadding: Utils.getSizeWithScreenRatio(8)
                            leftPadding: Utils.getSizeWithScreenRatio(20)
                            visible: magicSearchBar.text.length != 0

                            background: Item {
                                anchors.fill: parent
                                Rectangle {
                                    id: popupBg
                                    radius: Utils.getSizeWithScreenRatio(16)
                                    color: DefaultStyle.panel
                                    anchors.fill: parent
                                    border.color: DefaultStyle.main1_500_main
                                    border.width: contactList.activeFocus ? 2 : 0
                                }
                                MultiEffect {
                                    source: popupBg
                                    anchors.fill: popupBg
                                    shadowEnabled: true
                                    shadowBlur: 0.1
                                    shadowColor: DefaultStyle.grey_1000
                                    shadowOpacity: 0.1
                                }
                            }

                            contentItem: AllContactListView {
                                id: contactList
                                width: listPopup.width - listPopup.leftPadding - listPopup.rightPadding
                                itemsRightMargin: Utils.getSizeWithScreenRatio(5) //(Actions have already 10 of margin)
                                showInitials: false
                                showContactMenu: false
                                showActions: true
                                showFavorites: false
                                selectionEnabled: false
                                searchOnEmpty: false

                                sectionsPixelSize: Typography.p2.pixelSize
                                sectionsWeight: Typography.p2.weight
                                sectionsSpacing: Utils.getSizeWithScreenRatio(5)

                                searchBarText: magicSearchBar.text
                                //: "Searchbar suggestions"
                                Accessible.name: qsTr("searchbar_suggestions_accessible_name")
                            }
                        }
                    }
                    RowLayout {
                        visible: SettingsCpp.autoAnswerActive
                        spacing: Utils.getSizeWithScreenRatio(10)
                        EffectImage {
                            id: autoAnswerStatus
                            visible: SettingsCpp.autoAnswerActive
                            Layout.preferredWidth: Utils.getSizeWithScreenRatio(32)
                            Layout.preferredHeight: Utils.getSizeWithScreenRatio(32)
                            imageSource: AppIcons.autoAnswer
                            colorizationColor: DefaultStyle.main1_500_main
                            Accessible.role: Accessible.StaticText
                            //: "Réponse automatique aux appels activée"
                            Accessible.name: qsTr("main_auto_answer_enabled_accessible_name")
                            HoverHandler {
                                id: autoAnswerStatusHover
                            }
                            ToolTip {
                                visible: autoAnswerStatusHover.hovered
                                //: "Réponse automatique aux appels activée"
                                text: qsTr("main_auto_answer_enabled_accessible_name")
                            }
                        }
                    }
                }
                Component {
                    id: mainStackLayoutComponent
                    StackLayout {
                        id: mainStackLayout
                        objectName: "mainStackLayout"
                        property int _currentIndex: tabbar.currentIndex
                        currentIndex: -1
                        onActiveFocusChanged: if (activeFocus && currentIndex >= 0)
                            children[currentIndex].forceActiveFocus()
                        on_CurrentIndexChanged: {
                            if (count > 0) {
                                if (_currentIndex >= count && tabbar.model[_currentIndex].link) {
                                    Qt.openUrlExternally(tabbar.model[_currentIndex].link);
                                } else if (_currentIndex >= 0) {
                                    currentIndex = _currentIndex;
                                    SettingsCpp.setLastActiveTabIndex(currentIndex);
                                }
                            }
                        }
                        Loader {
                            active: mainStackLayout.currentIndex === 0
                            sourceComponent: CallPage {
                                id: callPage
                                Connections {
                                    target: mainItem
                                    function onCallCreated() {
                                        callPage.goToCallHistory();
                                    }
                                    function onOpenCallHistory() {
                                        callPage.goToCallHistory();
                                    }
                                }
                                onCreateContactRequested: (name, address) => {
                                    mainItem.createContact(name, address);
                                }
                                leftOnly: mainItem.phoneMode
                                onPhoneRequested: mainItem.goToPhone()
                                onGoToCallForwardSettings: {
                                    var page = settingsPageComponent.createObject(parent, {
                                        defaultIndex: 1
                                    });
                                    openContextualMenuComponent(page);
                                }
                            }
                        }
                        Loader {
                            active: mainStackLayout.currentIndex === 1
                            sourceComponent: ContactPage {
                                id: contactPage
                                Connections {
                                    target: mainItem
                                    function onCreateContactRequested(name, address) {
                                        contactPage.createContact(name, address);
                                    }
                                    function onDisplayContactRequested(contactAddress) {
                                        contactPage.initialFriendToDisplay = contactAddress;
                                    }
                                }
                            }
                        }
                        Loader {
                            active: mainStackLayout.currentIndex === 2
                            sourceComponent: ChatPage {
                                id: chatPage
                                Connections {
                                    target: mainItem
                                    function onDisplayChatRequested(contactAddress) {
                                        console.log("display chat requested, open with address", contactAddress);
                                        chatPage.remoteAddress = "";
                                        chatPage.remoteAddress = contactAddress;
                                    }
                                    function onOpenChatRequested(chat) {
                                        console.log("open chat requested, open", chat.core.title);
                                        chatPage.openChatRequested(chat);
                                    }
                                }
                                onSelectedChatGuiChanged: {
                                    magicSearchBar.clearText()
                                    magicSearchBar.focus = false;
                                }
                            }
                        }

                        Loader {
                            active: mainStackLayout.currentIndex === 3
                            sourceComponent: Component {
                                id: meetingComp
                                MeetingPage {
                                    id: meetingPage
                                    Connections {
                                        target: mainItem
                                        function onScheduleMeetingRequested(subject, addresses) {
                                            meetingPage.createPreFilledMeeting(subject, addresses);
                                        }
                                    }
                                }
                            }
                        }

                    }
                }
                Component {
                    id: accountSettingsPageComponent
                    AccountSettingsPage {
                        onGoBack: closeContextualMenuComponent(true)
                        onAccountRemoved: {
                            closeContextualMenuComponent();
                            mainItem.accountRemoved();
                        }
                    }
                }
                Component {
                    id: settingsPageComponent
                    SettingsPage {
                        objectName: "settingsPage"
                        onGoBack: closeContextualMenuComponent(true)
                    }
                }
                Component {
                    id: recordingsPageComponent
                    RecordPage {
                    }
                }
                Component {
                    id: helpPageComponent
                    HelpPage {
                        onGoBack: closeContextualMenuComponent(true)
                    }
                }
                Control.StackView {
                    id: mainStackView
                    property Transition noTransition: Transition {
                        PropertyAnimation {
                            property: "opacity"
                            from: 1
                            to: 1
                            duration: 0
                        }
                    }
                    pushEnter: noTransition
                    pushExit: noTransition
                    popEnter: noTransition
                    popExit: noTransition
                    Layout.topMargin: mainItem.onPhone ? Utils.getSizeWithScreenRatio(20) : 0
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    initialItem: mainStackLayoutComponent
                }
            }
            KeypadPanel {
                id: keypad
                visible: mainItem.onPhone
                Layout.fillHeight: true
                Layout.preferredWidth: Utils.getSizeWithScreenRatio(396)
                Layout.topMargin: Utils.getSizeWithScreenRatio(28)
                Layout.bottomMargin: Utils.getSizeWithScreenRatio(28)
                Layout.rightMargin: Utils.getSizeWithScreenRatio(28)
                accountProxy: mainItem.accounts
                onRecordingsRequested: mainItem.openRecordings()
                Connections {
                    target: mainItem
                    function onCallCreated() { keypad.clear() }
                }
            }
        }
    }
}
