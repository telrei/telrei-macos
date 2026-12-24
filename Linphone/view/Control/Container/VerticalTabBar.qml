import QtQuick
import QtQuick.Layouts
import QtQuick.Controls.Basic as Control
import QtQuick.Effects
import Linphone
import SettingsCpp
import CustomControls 1.0
import 'qrc:/qt/qml/Linphone/view/Control/Tool/Helper/utils.js' as Utils

Control.TabBar {
	id: mainItem
    //spacing: Utils.getSizeWithScreenRatio(32)
    topPadding: 0
    leftPadding: 0
    rightPadding: 0
    spacing: Utils.getSizeWithScreenRatio(5)
	// The Phone screen shares the first tab, so that tab is not shown as selected then
	property bool dimmed: false
	signal tabClicked(int index)

	property var model

	property AccountGui defaultAccount

	property int visibleCount: 0

	
	// Call it after model is ready. If done before, Repeater will not be updated
	function initButtons(){
		actionsRepeater.model = mainItem.model
	}
	property int arrowActivationIndex: -1
	function focusTab(fromIndex, step) {
		for (var i = fromIndex + step; i >= 0 && i < mainItem.count; i += step) {
			var tab = mainItem.itemAt(i)
			if (tab && tab.visible) {
				var entry = mainItem.model ? mainItem.model[i] : undefined
				mainItem.arrowActivationIndex = entry && entry.link ? -1 : i
				tab.forceActiveFocus(step > 0 ? Qt.TabFocusReason : Qt.BacktabFocusReason)
				return
			}
		}
	}
	function activateArrowTarget(index) {
		if (index < 0 || index !== mainItem.arrowActivationIndex)
			return
		mainItem.arrowActivationIndex = -1
		var tab = mainItem.itemAt(index)
		if (tab && tab.visible && tab.activeFocus && index !== mainItem.currentIndex)
			mainItem.setCurrentIndex(index)
	}
	function updateVisibleCount() {
		mainItem.visibleCount = 0
		contentChildren.forEach(child => {
			if (child.visible) mainItem.visibleCount = mainItem.visibleCount + 1
		})
	}
	
	onDefaultAccountChanged: {
		if (defaultAccount) defaultAccount.core?.lRefreshNotifications()
	}

    Connections {
        target: SettingsCpp
        function onDisableMeetingsFeatureChanged() {
            initButtons()
        }
        function onDisableChatFeatureChanged() {
            initButtons()
        }
    }
	
    contentItem: ListView {
        model: mainItem.contentModel
        currentIndex: mainItem.currentIndex
        spacing: mainItem.spacing
        orientation: ListView.Vertical
        interactive: false
    }

	background: Item {}

    Repeater {
		id: actionsRepeater
		Control.TabButton {
			id: tabButton
			objectName: "mainTab" + index
			width: mainItem.width
			implicitHeight: Utils.getSizeWithScreenRatio(46)
			Binding on height {
				when: !tabButton.visible
				value: 0
			}
			readonly property bool isCurrent: mainItem.currentIndex === index && !(mainItem.dimmed && index === 0)
			hoverEnabled: true
			visible: modelData?.visible != undefined ? modelData.visible : true
			onVisibleChanged: mainItem.updateVisibleCount()
			text: modelData.label
			property bool keyboardFocus: FocusHelper.keyboardFocus
			focusPolicy: Qt.StrongFocus
			activeFocusOnTab: mainItem.currentIndex < 0 ? TabBar.index === 0 : TabBar.index === mainItem.currentIndex
			Accessible.name: tabBadge.visible ? text + ", " + tabBadge.Accessible.name : text
			Accessible.selectable: true
			Accessible.selected: TabBar.index === mainItem.currentIndex
			TabBar.onIndexChanged: if (TabBar.index >= 0 && TabBar.index === mainItem.currentIndex) checked = true
			Accessible.onCheckableChanged: if (Qt.platform.os === "windows" && Accessible.checkable) Accessible.checkable = false
			Accessible.onCheckedChanged: if (Qt.platform.os === "windows" && Accessible.checked) Accessible.checked = false
			Component.onCompleted: if (Qt.platform.os === "windows") {
				Accessible.checkable = false
				Accessible.checked = false
			}
			UnreadNotification {
				id: tabBadge
				focusPolicy: Qt.NoFocus
				activeFocusOnTab: false
				badgeType: modelData.label
				kind: index === 0 ? "missedCalls" : index === 2 ? "unreadMessages" : ""
				unread: !defaultAccount
				? -1
				: index === 0 
					? defaultAccount.core?.unreadCallNotifications || -1
					: index === 2 
						? defaultAccount.core?.unreadMessageNotifications || -1
						: 0
				anchors.right: parent.right
                anchors.rightMargin: Utils.getSizeWithScreenRatio(14)
				anchors.verticalCenter: parent.verticalCenter
			}
			MouseArea {
				anchors.fill: tabButton
				cursorShape: tabButton.hovered ? Qt.PointingHandCursor : Qt.ArrowCursor
				acceptedButtons: Qt.NoButton				
			}
			background: Rectangle {
				anchors.fill: tabButton
				radius: Utils.getSizeWithScreenRatio(12)
				gradient: Gradient {
					orientation: Gradient.Horizontal
					GradientStop { position: 0; color: tabButton.isCurrent ? "#1A5FC9" : tabButton.hovered ? "#1D2997FF" : "transparent" }
					GradientStop { position: 1; color: tabButton.isCurrent ? "#2997FF" : tabButton.hovered ? "#1D2997FF" : "transparent" }
				}
				border.color: "white"
				border.width: tabButton.keyboardFocus ? Utils.getSizeWithScreenRatio(2) : 0
			}
			contentItem: RowLayout {
				spacing: Utils.getSizeWithScreenRatio(13)
				EffectImage {
					id: buttonIcon
					imageSource: tabButton.isCurrent ? modelData.selectedIcon : modelData.icon
					Layout.leftMargin: Utils.getSizeWithScreenRatio(10)
					Layout.preferredWidth: Utils.getSizeWithScreenRatio(21)
					Layout.preferredHeight: Utils.getSizeWithScreenRatio(21)
					fillMode: Image.PreserveAspectFit
					colorizationColor: tabButton.isCurrent ? DefaultStyle.grey_0 : DefaultStyle.keypad_icon
					useColor: !modelData.colored
				}
				Text {
					id: buttonText
					text: modelData.label
					font.weight: Font.Medium
					font.pixelSize: Utils.getSizeWithScreenRatio(15.5)
					color: tabButton.isCurrent ? DefaultStyle.grey_0 : DefaultStyle.keypad_icon
					maximumLineCount: 1
					Layout.fillWidth: true
				}
			}
			Keys.onPressed: event => {
				if (event.key === Qt.Key_Down || event.key === Qt.Key_Up || event.key === Qt.Key_Right || event.key === Qt.Key_Left) {
					event.accepted = true
					mainItem.focusTab(TabBar.index, event.key === Qt.Key_Down || event.key === Qt.Key_Right ? 1 : -1)
				} else if (event.key === Qt.Key_Tab || event.key === Qt.Key_Backtab) {
					mainItem.activateArrowTarget(TabBar.index)
					var forward = event.key === Qt.Key_Tab && !(event.modifiers & Qt.ShiftModifier)
					var stop = mainItem.itemAt(mainItem.currentIndex) || tabButton
					var next = stop.nextItemInFocusChain(forward)
					if (next && next !== tabButton) {
						event.accepted = true
						next.forceActiveFocus(forward ? Qt.TabFocusReason : Qt.BacktabFocusReason)
					}
				}
			}
			Keys.onReleased: event => {
				if ((event.key === Qt.Key_Down || event.key === Qt.Key_Up || event.key === Qt.Key_Right || event.key === Qt.Key_Left) && !event.isAutoRepeat) {
					event.accepted = true
					mainItem.activateArrowTarget(TabBar.index)
				}
			}
			onActiveFocusChanged: if (!activeFocus && mainItem.arrowActivationIndex === TabBar.index) mainItem.arrowActivationIndex = -1
			Accessible.onPressAction: tabButton.clicked()
			onClicked: {
				mainItem.tabClicked(TabBar.index)
				mainItem.setCurrentIndex(TabBar.index)
				if (tabButton.keyboardFocus)
					//: "Onglet %1 sélectionné"
					tabButton.Accessible.announce(qsTr("tab_selected_accessible_announcement").arg(modelData.label))
			}
		}
	}
}
