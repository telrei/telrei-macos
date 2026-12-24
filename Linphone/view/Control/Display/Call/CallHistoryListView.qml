import QtQuick
import QtQuick.Effects
import QtQuick.Layouts
import QtQuick.Controls.Basic as Control
import Linphone
import UtilsCpp
import SettingsCpp
import CustomControls 1.0
import "qrc:/qt/qml/Linphone/view/Style/buttonStyle.js" as ButtonStyle
import "qrc:/qt/qml/Linphone/view/Control/Tool/Helper/utils.js" as Utils

ListView {
    Accessible.role: Accessible.List
    Accessible.name: qsTr("call_history_list_accessible_name")
    id: mainItem
    clip: true
    keyNavigationEnabled: false // We will reimplement the keyNavigation
    activeFocusOnTab: true

    property SearchBar searchBar
    property Item navigationUpItem: searchBar
    property int filterType: CallHistoryProxy.All
    property bool loading: false
    property string searchText: searchBar?.text
    property real busyIndicatorSize: Utils.getSizeWithScreenRatio(60)
    property bool keyboardFocus: FocusHelper.keyboardFocus
    property bool lastFocusByNavigationKeyboard: false // Workaround to get the correct focusReason

    signal resultsReceived
    signal contextMenuRequested(var origin)

    onResultsReceived: {
        loading = false
    }

    property bool filterSwitching: false
    function applyFilterType() {
        if (callHistoryProxy.filterType === filterType)
            return
        filterSwitching = true
        contentY = contentY
        callHistoryProxy.filterType = filterType
        callHistoryProxy.maxDisplayItems = callHistoryProxy.initialDisplayItems
        currentIndex = count > 0 ? 0 : -1
        positionViewAtBeginning()
        filterSwitching = false
    }
    onFilterTypeChanged: applyFilterType()

    model: CallHistoryProxy {
        id: callHistoryProxy
        onListAboutToBeReset: loading = true
        filterText: mainItem.searchText
        onFilterTextChanged: maxDisplayItems = initialDisplayItems
        initialDisplayItems: Math.max(20, Math.round(2 * mainItem.height / Utils.getSizeWithScreenRatio(56)))
        displayItemsStep: 3 * initialDisplayItems / 2
        onModelAboutToBeReset: loading = true
        onModelReset: {
            mainItem.resultsReceived()
        }
    }
    flickDeceleration: 10000
    spacing: 0

    Keys.onPressed: event => {
        if (event.key == Qt.Key_Escape) {
            console.log("Back")
            searchBar.forceActiveFocus(Qt.BacktabFocusReason)
            event.accepted = true
        }

        // Re-implement key navigation to have Qt.TabFocusReason and Qt.BacktabFocusReason instead of Qt.OtherFocusReason when using arrows to navigate in listView
        else if (event.key === Qt.Key_Up) {
            if(currentIndex === 0){
                navigationUpItem.forceActiveFocus(Qt.BacktabFocusReason)
                lastFocusByNavigationKeyboard = false
            }else{
                decrementCurrentIndex()
                currentItem.forceActiveFocus(Qt.BacktabFocusReason) // The focusReason is created by QT later, need to create a workaround
                lastFocusByNavigationKeyboard = true
            }
            event.accepted = true
        }
        else if(event.key === Qt.Key_Down){
            incrementCurrentIndex()
            currentItem.forceActiveFocus(Qt.TabFocusReason) // The focusReason is created by QT later, need to create a workaround
            lastFocusByNavigationKeyboard = true
            event.accepted = true
        }
    }

    Component.onCompleted: {
        cacheBuffer = Math.max(mainItem.height, 0)
        applyFilterType()
    }
    // remove binding loop
    // onContentHeightChanged: Qt.callLater(function () {
    //     if (mainItem)
    //         mainItem.cacheBuffer = Math?.max(contentHeight, 0) || 0
    // })

    onActiveFocusChanged: if (activeFocus && currentIndex < 0 && count > 0) currentIndex = 0
    onCountChanged: {
        if (currentIndex < 0 && count > 0) {
            mainItem.currentIndex = 0 // Select first item after loading model
        }
        if (atYBeginning)
            positionViewAtBeginning() // Stay at beginning
    }
    Connections {
        target: deleteHistoryPopup
        function onAccepted() {
            mainItem.model.removeAllEntries()
        }
    }

    onAtYEndChanged: {
        if (atYEnd && count > 0) {
            callHistoryProxy.displayMore()
        }
    }
    //----------------------------------------------------------------
    function moveToCurrentItem() {
        if (mainItem.currentIndex >= 0 && !mainItem.filterSwitching)
            Utils.updatePosition(mainItem, mainItem)
    }
    onCurrentItemChanged: {
        moveToCurrentItem()
    }
    // Update position only if we are moving to current item and its position is changing.
    property var _currentItemY: currentItem?.y
    on_CurrentItemYChanged: if (_currentItemY && moveAnimation.running) {
        moveToCurrentItem()
    }
    Behavior on contentY {
        enabled: !mainItem.filterSwitching
        NumberAnimation {
            id: moveAnimation
            duration: 500
            easing.type: Easing.OutExpo
            alwaysRunToEnd: true
        }
    }

    //----------------------------------------------------------------

    BusyIndicator {
        anchors.horizontalCenter: mainItem.horizontalCenter
        visible: mainItem.loading
        height: visible ? mainItem.busyIndicatorSize : 0
        width: mainItem.busyIndicatorSize
        indicatorHeight: mainItem.busyIndicatorSize
        indicatorWidth: mainItem.busyIndicatorSize
        indicatorColor: DefaultStyle.main1_500_main
    }

    // Qt bug: sometimes, containsMouse may not be send and update on each MouseArea.
    // So we need to use this variable to switch off all hovered items.
    property int lastMouseContainsIndex: -1
    delegate: FocusScope {
        id: callHistoryDelegate
        Accessible.ignored: true
        Component.onCompleted: Qt.callLater(() => callHistoryDelegate.Accessible.ignored = true)
        visible: !mainItem.loading
        width: mainItem.width
        height: Utils.getSizeWithScreenRatio(68)

        RowLayout {
            z: 1
            anchors.fill: parent
            anchors.leftMargin: Utils.getSizeWithScreenRatio(20)
            anchors.rightMargin: Utils.getSizeWithScreenRatio(8)
            spacing: Utils.getSizeWithScreenRatio(14)
            Avatar {
                id: historyAvatar
                property var contactObj: UtilsCpp.findFriendByAddress(modelData.core.remoteAddress)
                contact: contactObj?.value || null
                displayNameVal: modelData.core.displayName
                secured: securityLevel === LinphoneEnums.SecurityLevel.EndToEndEncryptedAndVerified
                width: Utils.getSizeWithScreenRatio(45)
                height: Utils.getSizeWithScreenRatio(45)
                isConference: modelData.core.isConference
                shadowEnabled: false
                asynchronous: false
            }
            ColumnLayout {
                Layout.fillWidth: true
                spacing: Utils.getSizeWithScreenRatio(4)
                Text {
                    Layout.fillWidth: true
                    maximumLineCount: 1
                    text: modelData.core.displayName
                    color: modelData.core.isMissed ? "#FF8A8A" : DefaultStyle.main2_800
                    font {
                        pixelSize: Utils.getSizeWithScreenRatio(15.5)
                        weight: Font.DemiBold
                    }
                }
                RowLayout {
                    spacing: Utils.getSizeWithScreenRatio(6)
                    EffectImage {
                        id: statusIcon
                        imageSource: modelData.core.status === LinphoneEnums.CallStatus.Declined
                                     || modelData.core.status
                                     === LinphoneEnums.CallStatus.DeclinedElsewhere
                                     || modelData.core.status === LinphoneEnums.CallStatus.Aborted
                                     || modelData.core.status === LinphoneEnums.CallStatus.EarlyAborted ? AppIcons.arrowElbow : modelData.core.isOutgoing ? AppIcons.arrowUpRight : AppIcons.arrowDownLeft
                        colorizationColor: modelData.core.status
                                           === LinphoneEnums.CallStatus.Declined
                                           || modelData.core.status
                                           === LinphoneEnums.CallStatus.DeclinedElsewhere
                                           || modelData.core.status
                                           === LinphoneEnums.CallStatus.Aborted
                                           || modelData.core.status
                                           === LinphoneEnums.CallStatus.EarlyAborted
                                           || modelData.core.status === LinphoneEnums.CallStatus.Missed ? DefaultStyle.danger_500_main : modelData.core.isOutgoing ? DefaultStyle.info_500_main : DefaultStyle.info_500_main
                        Layout.preferredWidth: Utils.getSizeWithScreenRatio(12)
                        Layout.preferredHeight: Utils.getSizeWithScreenRatio(12)
                        transform: Rotation {
                            angle: modelData.core.isOutgoing
                                   && (modelData.core.status === LinphoneEnums.CallStatus.Declined
                                       || modelData.core.status
                                       === LinphoneEnums.CallStatus.DeclinedElsewhere
                                       || modelData.core.status === LinphoneEnums.CallStatus.Aborted
                                       || modelData.core.status
                                       === LinphoneEnums.CallStatus.EarlyAborted) ? 180 : 0
                            origin {
                                x: statusIcon.width / 2
                                y: statusIcon.height / 2
                            }
                        }
                    }
                    Text {
                        // text: modelData.core.date
                        text: (modelData.core.isMissed ? qsTr("Missed") + ", " : "") + UtilsCpp.formatDate(modelData.core.date).replace(" | ", ", ")
                        color: DefaultStyle.main2_500_main
                        font {
                            pixelSize: Utils.getSizeWithScreenRatio(13)
                        }
                    }
                }
            }
            BigButton {
                id: callButton
                visible: !modelData.core.isConference || !SettingsCpp.disableMeetingsFeature
                style: ButtonStyle.noBackground
                icon.source: AppIcons.phone
                contentImageColor: "#7FBCFF"
                icon.width: Utils.getSizeWithScreenRatio(20)
                icon.height: Utils.getSizeWithScreenRatio(20)
                focus: false
                activeFocusOnTab: false
                asynchronous: false
                
                //: Call %1
                Accessible.name: qsTr("call_name_accessible_button").arg(historyAvatar.displayNameVal)
                onClicked: {
                    if (modelData.core.isConference) {
                        var callsWindow = UtilsCpp.getOrCreateCallsWindow()
                        callsWindow.setupConference(
                                    modelData.core.conferenceInfo)
                        UtilsCpp.smartShowWindow(callsWindow)
                    } else {
                        UtilsCpp.createCall(modelData.core.remoteAddress)
                    }
                }
                Keys.onPressed: event => {
                    if (event.key === Qt.Key_Left){
                        backgroundMouseArea.forceActiveFocus(Qt.BacktabFocusReason)
                        lastFocusByNavigationKeyboard = true;
                    }
                }
                onActiveFocusChanged: {
                    if (!activeFocus) {
                        console.log("Unfocus button");
                        callButton.focus = false // Make sure to be unfocusable (could be when called by forceActiveFocus)
                        backgroundMouseArea.focus = true
                    }
                }
            }
        }
        MouseArea {
            id: backgroundMouseArea
            objectName: "callHistoryRow"
            Accessible.role: Accessible.ListItem
            Accessible.onPressAction: mainItem.currentIndex = model.index
            Accessible.focusable: true
            hoverEnabled: true
            anchors.fill: parent
            focus: true
            property bool keyboardFocus: FocusHelper.keyboardFocus || activeFocus && lastFocusByNavigationKeyboard

            //: %1 - %2 - %3 - right arrow for call-back button
            Accessible.name: qsTr("call_history_entry_accessible_name").arg(
                    //: "Appel manqué"
                    modelData.core.isMissed ? qsTr("notification_missed_call_title")
                    //: "Appel sortant"
                    : modelData.core.isOutgoing ? qsTr("call_outgoing")
                    //: "Appel entrant"
                    : qsTr("call_audio_incoming")
                ).arg(historyAvatar.displayNameVal).arg(UtilsCpp.formatDate(modelData.core.date))
            
            onContainsMouseChanged: {
                if (containsMouse)
                    mainItem.lastMouseContainsIndex = index
                else if (mainItem.lastMouseContainsIndex == index)
                    mainItem.lastMouseContainsIndex = -1
            }
            Rectangle {
                anchors.fill: parent
                visible: mainItem.lastMouseContainsIndex === index || mainItem.currentIndex === index
                gradient: Gradient {
                    orientation: Gradient.Horizontal
                    GradientStop { position: 0; color: mainItem.currentIndex === index ? "#661A5FC9" : "#1D2997FF" }
                    GradientStop { position: 1; color: mainItem.currentIndex === index ? "#2E2997FF" : "#1D2997FF" }
                }
                border.color: "white"
                border.width: backgroundMouseArea.keyboardFocus ? Utils.getSizeWithScreenRatio(2) : 0
                Rectangle {
                    visible: mainItem.currentIndex === index
                    width: Utils.getSizeWithScreenRatio(3)
                    height: parent.height
                    color: DefaultStyle.telrei_blue
                }
            }
            Rectangle {
                anchors.bottom: parent.bottom
                width: parent.width
                height: 1
                color: DefaultStyle.line
            }
            onPressed: {
                mainItem.currentIndex = model.index
                mainItem.forceActiveFocus()
                mainItem.lastFocusByNavigationKeyboard = false
            }
            Keys.onPressed: event => {
                if(event.key === Qt.Key_Right){
                    callButton.forceActiveFocus(Qt.TabFocusReason)
                } else if (event.key === Qt.Key_Menu || (event.key === Qt.Key_F10 && (event.modifiers & Qt.ShiftModifier))) {
                    mainItem.currentIndex = model.index
                    mainItem.contextMenuRequested(backgroundMouseArea)
                    event.accepted = true
                }
            }
        }
    }
}
