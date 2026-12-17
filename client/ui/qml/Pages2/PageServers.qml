pragma ComponentBehavior: Bound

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
import "../Components/PanelFormat.js" as PanelFormat

PageType {
    id: root

    property string protocolFilter: ""

    readonly property var protocolFamilies: {
        const counts = {}
        const order = []
        const servers = PanelController.servers
        for (let i = 0; i < servers.length; ++i) {
            const services = servers[i].services || []
            for (let j = 0; j < services.length; ++j) {
                const family = PanelFormat.protocolFamily(services[j].protocol)
                if (counts[family] === undefined) {
                    counts[family] = 0
                    order.push(family)
                }
                counts[family] += 1
            }
        }
        return order.map(family => ({ name: family, count: counts[family] }))
    }

    readonly property var visibleServices: {
        const query = searchField.text.trim().toLowerCase()
        const rows = []
        const servers = PanelController.servers.slice().sort((a, b) => (a.sort_order || 0) - (b.sort_order || 0))
        for (let i = 0; i < servers.length; ++i) {
            const server = servers[i]
            const haystack = ((server.name || "") + " " + (server.city || "") + " " + (server.country_code || "")).toLowerCase()
            if (query !== "" && haystack.indexOf(query) < 0) {
                continue
            }
            const services = server.services || []
            for (let j = 0; j < services.length; ++j) {
                if (root.protocolFilter === "" || PanelFormat.protocolFamily(services[j].protocol) === root.protocolFilter) {
                    rows.push({ server: server, service: services[j] })
                }
            }
        }
        return rows
    }

    FlickableType {
        anchors.top: parent.top
        contentHeight: content.implicitHeight

        ColumnLayout {
            id: content

            anchors.top: parent.top
            anchors.left: parent.left
            anchors.right: parent.right
            spacing: 0

            NavigationBarType {
                Layout.fillWidth: true
                title: qsTr("Servers")

                IconButtonType {
                    icon.source: "qrc:/images/controls/refresh-cw.svg"
                    enabled: !PanelController.isBusy
                    Accessible.name: qsTr("Refresh")
                    onClicked: PanelController.refresh()
                }
            }

            SearchFieldType {
                id: searchField

                Layout.fillWidth: true
                Layout.leftMargin: 16
                Layout.rightMargin: 16
                placeholderText: qsTr("Search country or server")
            }

            Flow {
                Layout.fillWidth: true
                Layout.topMargin: 12
                Layout.leftMargin: 16
                Layout.rightMargin: 16
                spacing: 8
                visible: root.protocolFamilies.length > 1

                ChipType {
                    text: qsTr("All")
                    checked: root.protocolFilter === ""
                    onClicked: root.protocolFilter = ""
                }

                Repeater {
                    model: root.protocolFamilies

                    delegate: ChipType {
                        required property var modelData

                        text: qsTr("%1 (%2)").arg(modelData.name).arg(modelData.count)
                        checked: root.protocolFilter === modelData.name
                        onClicked: root.protocolFilter = modelData.name
                    }
                }
            }

            Repeater {
                model: root.visibleServices

                delegate: RadioItemType {
                    required property var modelData

                    Layout.fillWidth: true
                    Layout.leftMargin: 16
                    Layout.rightMargin: 16
                    text: modelData.service.title
                    subtitle: modelData.server.name
                    flagCode: PanelFormat.flagCode(modelData.server.country_code)
                    checked: modelData.service.id === PanelController.selectedServiceId
                    onClicked: PanelController.selectService(modelData.service.id)
                }
            }

            EmptyStateType {
                Layout.fillWidth: true
                Layout.topMargin: 24
                visible: root.visibleServices.length === 0
                title: PanelController.servers.length === 0 ? qsTr("No servers are available on your subscription yet")
                                                            : qsTr("Nothing matches your search")
            }

            Item {
                Layout.preferredHeight: 24
            }
        }
    }
}
