/**
* Qml template used for overview pages : Calls, Contacts, Conversations, Meetings, Settings
**/

import QtQuick
import QtQuick.Layouts
import QtQuick.Controls.Basic as Control

import Linphone
import UtilsCpp
import 'qrc:/qt/qml/Linphone/view/Style/buttonStyle.js' as ButtonStyle
import "qrc:/qt/qml/Linphone/view/Control/Tool/Helper/utils.js" as Utils

FocusScope {
	id: mainItem
	property string noItemButtonText
	property string newItemIconSource
	property string emptyListText
	property bool showDefaultItem: true
	property color rightPanelColor: "transparent"
	property bool leftOnly: false // the Phone screen: only the list, the keypad is beside it
	property string emptyStateIcon: AppIcons.usersThree
	property string emptyListDetail
	property alias leftPanelContent: leftPanel.children
	property alias rightPanelStackView: rightPanelStackView
	property alias rightPanel: rightPanel
	property int rightPanelStackTopMargin: 0
	property int rightPanelStackBottomMargin: 0
	signal noItemButtonPressed()

	Control.SplitView {
		id: splitView
		anchors.fill: parent
		anchors.leftMargin: Utils.getSizeWithScreenRatio(28)
		anchors.rightMargin: Utils.getSizeWithScreenRatio(28)
		anchors.topMargin: mainItem.leftOnly ? 0 : Utils.getSizeWithScreenRatio(26)
		anchors.bottomMargin: Utils.getSizeWithScreenRatio(28)

		handle: Item {
			implicitWidth: Utils.getSizeWithScreenRatio(26)
		}
		ColumnLayout {
			id: leftPanel
			spacing:0
			// Control.SplitView.fillWidth:false
			Control.SplitView.fillHeight: true
			Control.SplitView.preferredWidth: Math.min(Utils.getSizeWithScreenRatio(396), splitView.width * 0.42)
    		Control.SplitView.minimumWidth: Utils.getSizeWithScreenRatio(260)
    		Control.SplitView.maximumWidth: mainItem.leftOnly ? Infinity : Utils.getSizeWithScreenRatio(500)
		}
		Rectangle {
			id: rightPanel
			visible: !mainItem.leftOnly
			color: "transparent"
			Control.SplitView.fillWidth: true
			Control.SplitView.fillHeight: true

			GlassPanel { anchors.fill: parent }

			StackLayout {
				currentIndex: mainItem.showDefaultItem ? 0 : 1
				anchors.fill: parent
				anchors.margins: 1
				ColumnLayout {
					id: defaultItem
					
					RowLayout {
						Layout.alignment: Qt.AlignHCenter
						Item {
							Layout.fillWidth: true
						}
						ColumnLayout {
                            spacing: Utils.getSizeWithScreenRatio(30)
							Item {
								Layout.fillHeight: true
							}
							SignalEmptyState {
								Layout.alignment: Qt.AlignHCenter
								icon: mainItem.emptyStateIcon
							}
							Text {
								text: mainItem.emptyListText
								Layout.alignment: Qt.AlignHCenter
								font {
                                    family: DefaultStyle.headingFont
                                    pixelSize: Utils.getSizeWithScreenRatio(29)
                                    weight: Font.Bold
								}
							}
							Text {
								visible: mainItem.emptyListDetail.length > 0
								text: mainItem.emptyListDetail
								Layout.alignment: Qt.AlignHCenter
								Layout.topMargin: Utils.getSizeWithScreenRatio(-20)
								color: DefaultStyle.main2_500_main
								font.pixelSize: Utils.getSizeWithScreenRatio(15.5)
							}
							BigButton {
								Layout.alignment: Qt.AlignHCenter
								icon.source: mainItem.newItemIconSource
								style: ButtonStyle.main
								text: mainItem.noItemButtonText
                                spacing: Utils.getSizeWithScreenRatio(8)
								onPressed: mainItem.noItemButtonPressed()
							}
							Item {
								Layout.fillHeight: true
							}
						}
						Item {
							Layout.fillWidth: true
						}
					}
					
				}
				Control.StackView {
					id: rightPanelStackView
					SignalEmptyState {
						// Nothing is picked in the list yet
						anchors.centerIn: parent
						visible: !rightPanelStackView.currentItem || rightPanelStackView.currentItem.objectName === "emptySelection"
						opacity: 0.55
						icon: mainItem.emptyStateIcon
					}
					Layout.fillWidth: true
					Layout.fillHeight: true
					Layout.topMargin: mainItem.rightPanelStackTopMargin
					Layout.bottomMargin: mainItem.rightPanelStackBottomMargin
					visible: false
				}
			}
		}
	}
}
