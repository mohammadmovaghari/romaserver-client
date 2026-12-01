import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

import PageEnum 1.0
import Style 1.0

import "./"
import "../Controls2"
import "../Controls2/TextTypes"
import "../Config"
import "../Components"

PageType {
    id: root

    property bool isControlsDisabled: false
    property bool isTabBarDisabled: false
    property bool isTabBarShown: true
    readonly property real tabBarHeight: tabBar.visible ? tabBar.height : 0

    LayoutMirroring.enabled: Qt.application.layoutDirection === Qt.RightToLeft
    LayoutMirroring.childrenInherit: true

    function openTab(index, page) {
        root.isTabBarShown = true
        tabBar.setCurrentIndex(index)
        tabBarStackView.goToTabBarPage(page)
    }

    function openFirstPage() {
        if (PanelController.isLoggedIn) {
            root.openTab(0, PageEnum.PageConnect)
        } else {
            root.isTabBarShown = false
            tabBarStackView.goToTabBarPage(PageEnum.PageLogin)
        }
    }

    Connections {
        target: PanelController

        function onLoggedInChanged() {
            root.openFirstPage()
        }

        function onRequestFailed(message) {
            PageController.showErrorMessage(message)
        }
    }

    Connections {
        target: tabBarStackView.currentItem
        ignoreUnknownSignals: true

        function onServersRequested() {
            root.openTab(1, PageEnum.PageServers)
        }

        function onSubscriptionRequested() {
            root.openTab(2, PageEnum.PageSubscription)
        }
    }

    Connections {
        target: PageController

        function onGoToPageHome() {
            root.openFirstPage()
        }

        function onGoToPageSettings() {
            root.openTab(3, PageEnum.PageMore)
        }

        function onGoToPageViewConfig() {
            var pagePath = PageController.getPagePath(PageEnum.PageSetupWizardViewConfig)
            tabBarStackView.push(pagePath, { "objectName" : pagePath }, StackView.PushTransition)
        }

        function onGoToShareConnectionPage(headerText, configContentHeaderText, configCaption, configExtension, configFileName) {
            var pagePath = PageController.getPagePath(PageEnum.PageShareConnection)
            tabBarStackView.push(pagePath,
                                 { "objectName" : pagePath,
                                     "headerText" : headerText,
                                     "configContentHeaderText" : configContentHeaderText,
                                     "configCaption" : configCaption,
                                     "configExtension" : configExtension,
                                     "configFileName" : configFileName
                                 },
                                 StackView.PushTransition)
        }

        function onDisableControls(disabled) {
            isControlsDisabled = disabled
        }

        function onDisableTabBar(disabled) {
            isTabBarDisabled = disabled
        }

        function onClosePage() {
            if (tabBarStackView.depth <= 1) {
                PageController.hideWindow()
                return
            }
            tabBarStackView.pop()
        }

        function onGoToPage(page, slide, pageProperties) {
            var pagePath = PageController.getPagePath(page)
            var properties = Object.assign({ "objectName" : pagePath }, pageProperties)

            if (slide) {
                tabBarStackView.push(pagePath, properties, StackView.PushTransition)
            } else {
                tabBarStackView.push(pagePath, properties, StackView.Immediate)
            }
        }

        function onGoToStartPage() {
            while (tabBarStackView.depth > 1) {
                tabBarStackView.pop()
            }
        }

        function onEscapePressed() {
            if (root.isControlsDisabled || root.isTabBarDisabled) {
                return
            }

            var pageName = tabBarStackView.currentItem.objectName
            if ((pageName === PageController.getPagePath(PageEnum.PageServers)) ||
                    (pageName === PageController.getPagePath(PageEnum.PageSubscription)) ||
                    (pageName === PageController.getPagePath(PageEnum.PageMore))) {
                PageController.goToPageHome()
            } else {
                PageController.closePage()
            }
        }
    }

    Connections {
        target: ConnectionController

        function onNoInstalledContainers() {
            PageController.setTriggeredByConnectButton(true)

            ServersUiController.setProcessedServerId(ServersUiController.defaultServerId)
            PageController.goToPage(PageEnum.PageSetupWizardEasy)
        }
    }

    Connections {
        target: InstallController

        function onInstallationErrorOccurred(error) {
            PageController.showBusyIndicator(false)

            PageController.showErrorMessage(error)

            var needCloseCurrentPage = false
            var currentPageName = tabBarStackView.currentItem.objectName

            if (currentPageName === PageController.getPagePath(PageEnum.PageSetupWizardInstalling)) {
                needCloseCurrentPage = true
            } else if (currentPageName === PageController.getPagePath(PageEnum.PageDeinstalling)) {
                needCloseCurrentPage = true
            }
            if (needCloseCurrentPage) {
                PageController.closePage()
            }
        }

        function onWrongInstallationUser(message) {
            onInstallationErrorOccurred(message)
        }

        function onUpdateContainerFinished(message, closePage) {
            PageController.showNotificationMessage(message)
            if (closePage) {
                PageController.closePage()
            }
        }

        function onCachedProfileCleared(message) {
            PageController.showNotificationMessage(message)
        }

        function onRemoveServerFinished(finishedMessage) {
            if (!ServersUiController.getServersCount()) {
                PageController.goToPageHome()
            } else {
                PageController.goToStartPage()
                PageController.goToPage(PageEnum.PageSettingsServersList)
            }
            PageController.showNotificationMessage(finishedMessage)
        }

        function onRemoveAllContainersFinished(finishedMessage) {
            if (tabBarStackView.currentItem.objectName === PageController.getPagePath(PageEnum.PageDeinstalling)) {
                PageController.closePage()
            }
            PageController.showNotificationMessage(finishedMessage)
        }

        function onRemoveContainerFinished(finishedMessage) {
            if (tabBarStackView.currentItem.objectName === PageController.getPagePath(PageEnum.PageDeinstalling)) {
                PageController.closePage()
            }
            PageController.closePage()
            PageController.showNotificationMessage(finishedMessage)
        }
    }

    Connections {
        target: ImportController

        function onImportErrorOccurred(error, goToPageHome) {
            PageController.showErrorMessage(error)
        }

        function onRestoreAppConfig(data) {
            PageController.showBusyIndicator(true)
            SettingsController.restoreAppConfigFromData(data)
            PageController.showBusyIndicator(false)
        }
    }

    Connections {
        target: SettingsController

        function onLoggingDisableByWatcher() {
            PageController.showNotificationMessage(qsTr("Logging was disabled after 14 days, log files were deleted"))
        }

        function onRestoreBackupFinished() {
            PageController.showNotificationMessage(qsTr("Settings restored from backup file"))
            PageController.goToPageHome()
        }

        function onLoggingStateChanged() {
            if (SettingsController.isLoggingEnabled) {
                var message = qsTr("Logging is enabled. Note that logs will be automatically" +
                                   "disabled after 14 days, and all log files will be deleted.")
                PageController.showNotificationMessage(message)
            }
        }
    }

    Connections {
        target: SubscriptionUiController

        function onErrorOccurred(error) {
            PageController.showErrorMessage(error)
        }
    }

    Connections {
        target: SubscriptionUiController

        function onApiConfigRemoved(message) {
            PageController.showNotificationMessage(message)
        }

        function onApiServerRemoved(message) {
            if (!ServersUiController.getServersCount()) {
                PageController.goToPageHome()
            } else {
                PageController.goToStartPage()
                PageController.goToPage(PageEnum.PageSettingsServersList)
            }
            PageController.showNotificationMessage(message)
        }

        function onInstallServerFromApiFinished(message, preferredDefaultIndex) {
            PageController.goToPageHome()
            PageController.showNotificationMessage(message)
        }

        function onBackgroundPurchaseCompleted(message) {
            if (!root.isTabBarShown) {
                PageController.goToPageHome()
            }
            PageController.showNotificationMessage(message)
        }

        function onChangeApiCountryFinished(message) {
            PageController.goToPageHome()
            PageController.showNotificationMessage(message)
        }

        function onReloadServerFromApiFinished(message) {
            PageController.goToPageHome()
            PageController.showNotificationMessage(message)
        }
    }

    StackViewType {
        id: tabBarStackView

        anchors.top: parent.top
        anchors.right: parent.right
        anchors.left: parent.left
        anchors.bottom: tabBar.top

        enabled: !root.isControlsDisabled

        function goToTabBarPage(page) {
            var pagePath = PageController.getPagePath(page)
            tabBarStackView.clear(StackView.Immediate)
            tabBarStackView.replace(pagePath, { "objectName" : pagePath }, StackView.Immediate)
        }

        Component.onCompleted: {
            root.openFirstPage()
            PanelController.refresh()
        }
    }

    PanelBlockingOverlay {
        anchors.fill: parent
        z: 10
        onAccountRequested: root.openTab(2, PageEnum.PageSubscription)
    }

    TabBarType {
        id: tabBar

        anchors.right: parent.right
        anchors.left: parent.left
        anchors.bottom: parent.bottom

        visible: root.isTabBarShown
                 && tabBarStackView.depth <= 1
                 && !(tabBarStackView.currentItem && tabBarStackView.currentItem.isTabBarHidden === true)

        // Also adjust TabBar position when keyboard appears (Android 14+ workaround)
        anchors.bottomMargin: PageController.imeHeight

        height: visible ? implicitHeight : 0

        enabled: !root.isControlsDisabled && !root.isTabBarDisabled

        TabBarButtonType {
            text: qsTr("Connect")
            icon.source: "qrc:/images/controls/power.svg"
            onClicked: tabBarStackView.goToTabBarPage(PageEnum.PageConnect)
        }

        TabBarButtonType {
            text: qsTr("Servers")
            icon.source: "qrc:/images/controls/globe-2.svg"
            onClicked: tabBarStackView.goToTabBarPage(PageEnum.PageServers)
        }

        TabBarButtonType {
            text: qsTr("Account")
            icon.source: "qrc:/images/controls/shield.svg"
            onClicked: tabBarStackView.goToTabBarPage(PageEnum.PageSubscription)
        }

        TabBarButtonType {
            text: qsTr("Settings")
            icon.source: "qrc:/images/controls/sliders.svg"
            onClicked: tabBarStackView.goToTabBarPage(PageEnum.PageMore)
        }
    }
}
