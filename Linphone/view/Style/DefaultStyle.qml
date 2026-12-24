pragma Singleton
import QtQuick
import Linphone
import SettingsCpp

QtObject {

	property var currentTheme: Themes.themes.hasOwnProperty(SettingsCpp.themeMainColor)
							  ? Themes.themes[SettingsCpp.themeMainColor]
							  : Themes.themes["orange"]
    property var main1_100: currentTheme.main100
    property var main1_200: currentTheme.main200
    property var main1_300: currentTheme.main300
    property var main1_500_main: currentTheme.main500
    property var main1_600: currentTheme.main600
    property var main1_700: currentTheme.main700

    property var main2_0: "#FFFFFF"
    property var main2_100: "#15305F"
    property var main2_200: "#1D4284"
    property var main2_300: "#2F508F"
    property var main2_400: "#7F98C4"
    property var main2_500_main: "#A9BFE2"
    property var main2_600: "#D5E2F7"
    property var main2_700: "#E8F0FD"
    property var main2_800: "#F1F6FF"
    property var main2_900: "#FFFFFF"

    // Telrei navy look: grey_0 stays white (text and icons on color), surface is the page behind it
    property var surface: "#0A1C40"
    property var panel: "#10264F"
    property var key: "#17336A"
    property var glass: "#D90A1C40"
    property var glass_line: "#3A62A8"
    property var line: "#24417A"
    property var field: "#D90A1C40"
    property var telrei_blue: "#2997FF"

    property var grey_0: "#FFFFFF"
    property var grey_100: "#0D2149"
    property var grey_200: "#2A4680"
    property var grey_300: "#2F508F"
    property var grey_400: "#8FA5CC"
    property var grey_500: "#1D3A72"
    property var grey_600: "#122A57"
    property var grey_850: "#3A62A8"
    property var grey_900: "#0A1C40"
    property var grey_1000: "#000000"

    property var keypad_surface: "#0D2149"
    property var keypad_field: "#081733"
    property var keypad_border: "#3A62A8"
    property var keypad_text: "#F1F6FF"
    property var keypad_text_muted: "#8FA8D2"
    property var keypad_icon: "#C0D1EE"
    property var keypad_icon_disabled: "#3A5488"

    property var warning_600: "#DBB820"
    property var warning_700: "#AF9308"
    property var danger_500_main: "#F2555A"
    property var warning_500_main: "#FFDC2E"
    property var danger_700: "#E5484D"
    property var danger_900: "#B93338"
    property var success_500_main: "#35C27A"
    property var success_700: "#2AA366"
    property var success_900: "#1F7F4E"
    property var info_500_main: "#5DB4FF"
    property var info_800_main: "#9FD2FF"

    property var vue_meter_light_green: "#6FF88D"
    property var vue_meter_dark_green: "#00D916"

    property var account_status_green: "#5FE0A0"
    property var account_status_background_green: "#143F4A"
    property var account_status_yellow: "#FFD978"
    property var account_status_background_yellow: "#3E3A2E"
    property var account_status_red: "#FF9A9A"
    property var account_status_background_red: "#43223F"
    property var account_status_grey: "#C0D1EE"
    property var account_status_background_grey: "#1D3A72"
    
    property real defaultHeight: 1007.0
    property real defaultWidth: 1512.0
    property real maxDp: 0.98
    property real dp: Math.min((Screen.width/Screen.height)/(defaultWidth/defaultHeight), maxDp)

    onDpChanged: {
        console.log("Screen ratio changed", dp)
        AppCpp.setScreenRatio(dp)
    }

    // Warning: Qt 6.8.1 (current version) and previous versions, Qt only support COLRv0 fonts. Don't try to use v1.
    property string emojiFont: "Noto Color Emoji"
    property string flagFont: "Noto Color Emoji"
    property string defaultFont: "Inter"
    property string headingFont: "Poppins"

    property var numericPadPressedButtonColor: "#1D4284"

    property var groupCallButtonColor: "#1D4284"

    property var placeholders: "#7F98C4"	// No name in design
    
}
