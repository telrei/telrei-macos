import QtQuick
import QtQuick.Effects
import QtQuick.Layouts
import QtQuick.Controls.Basic as Control
import Linphone
import UtilsCpp
import 'qrc:/qt/qml/Linphone/view/Control/Tool/Helper/utils.js' as Utils
import 'qrc:/qt/qml/Linphone/view/Style/buttonStyle.js' as ButtonStyle

AbstractMainPage {

	id: mainItem
	showDefaultItem: false
	
	property var layoutsPath
	property var titleText

	signal goBack()
	signal goBackRequested()
	
	function layoutUrl(name) {
		return layoutsPath+"/"+name+".qml"
	}
	
	property var families
	property var defaultIndex: -1
	property bool showBack: true
	
	leftPanelContent: ColumnLayout {
		id: leftPanel
		Layout.fillWidth: true
		Layout.fillHeight: true
        property real sideMargin: 0
        spacing: Utils.getSizeWithScreenRatio(18)
		RowLayout {
			Layout.fillWidth: true
			Layout.leftMargin: leftPanel.sideMargin
			Layout.rightMargin: leftPanel.sideMargin
            spacing: Utils.getSizeWithScreenRatio(5)
			Button {
				id: backButton
				visible: mainItem.showBack
				icon.width: Utils.getSizeWithScreenRatio(24)
				icon.height: Utils.getSizeWithScreenRatio(24)
				Layout.preferredWidth: Utils.getSizeWithScreenRatio(30)
				Layout.preferredHeight: Utils.getSizeWithScreenRatio(30)
				icon.source: AppIcons.leftArrow
				style: ButtonStyle.noBackground
				focus: true
				onClicked: {
					mainItem.goBackRequested()
				}
				//: Back to previous menu
				Accessible.name: qsTr("back_previous_menu_accessible_name")
			}
			Text {
				Accessible.role: Accessible.Heading
				Accessible.name: text
				text: titleText
				color: DefaultStyle.main2_700
				font: Typography.h2
			}
			Item {
				Layout.fillWidth: true
			}
		}
		
		Item {
			Layout.fillWidth: true
			Layout.preferredHeight: Math.min(familiesList.contentHeight + 2, leftPanel.height - y)
			GlassPanel { anchors.fill: parent }
		ListView {
			id: familiesList
			anchors.fill: parent
			anchors.margins: 1
			clip: true
			model: mainItem.families
			property int selectedIndex: mainItem.defaultIndex != -1 ? mainItem.defaultIndex : 0
			spacing: 0
			Accessible.role: Accessible.List
			//: Settings page selection
			Accessible.name: qsTr("settings_page_selection_accessible_name")
			keyNavigationEnabled: false

			function focusEntry(from, step) {
				for (var i = from + step; i >= 0 && i < count; i += step) {
					var entry = itemAtIndex(i)
					if (entry && entry.visible) {
						entry.forceActiveFocus(step > 0 ? Qt.TabFocusReason : Qt.BacktabFocusReason)
						return
					}
				}
			}
			
			delegate: SettingsMenuItem {
				titleText: modelData.title
				subTitleText: modelData.subTitle || ""
				iconUrl: modelData.icon || AppIcons.settings
				visible: modelData.visible != undefined ? modelData.visible : true
				enabled: visible
				isFirst: index === 0
				isLast: index === familiesList.count - 1
				isSelected: familiesList.selectedIndex == index
				focus: index == familiesList.selectedIndex
				focusPolicy: !visible ? Qt.NoFocus : index == familiesList.selectedIndex ? Qt.StrongFocus : Qt.ClickFocus
				Keys.onUpPressed: familiesList.focusEntry(index, -1)
				Keys.onDownPressed: familiesList.focusEntry(index, 1)
				onSelected: {
					familiesList.selectedIndex = index
					rightPanelStackView.clear()
					rightPanelStackView.push(layoutUrl(modelData.layout), { titleText: modelData.title, model: modelData.model, container: rightPanelStackView})
				}
			}
		}
		}
		Item { Layout.fillHeight: true }
		Component.onCompleted: {
			let initialEntry = mainItem.families[familiesList.selectedIndex]
			rightPanelStackView.push(layoutUrl(initialEntry.layout), { titleText: initialEntry.title, model: initialEntry.model, container: rightPanelStackView})
			familiesList.currentIndex = familiesList.selectedIndex
		}
	}
	Control.StackView.onActivated: {
	    familiesList.forceActiveFocus(FocusNavigator.doesLastFocusWasKeyboard() ? Qt.TabFocusReason : Qt.MouseFocusReason)
    }
}
