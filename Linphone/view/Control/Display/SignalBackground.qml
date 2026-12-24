import QtQuick
import Linphone

// Navy with the Telrei signal lines, behind every Telrei window
Rectangle {
	id: mainItem
	property bool calm: true // fewer bright lines, for the working screens
	color: DefaultStyle.surface
	Image {
		anchors.fill: parent
		source: mainItem.calm ? AppIcons.telreiSignalCalm : AppIcons.telreiSignalBackground
		fillMode: Image.PreserveAspectCrop
		horizontalAlignment: Image.AlignLeft
		verticalAlignment: Image.AlignBottom
		smooth: true
		mipmap: true
		Accessible.ignored: true
	}
}
