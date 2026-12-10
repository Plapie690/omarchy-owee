import QtQuick
import qs.Commons as Commons
import "WeatherModel.js" as WeatherModel
import "i18n" as L10n

Item {
  id: root
  property var formats: null
  property var hours: []
  property var hourDetails: []
  property var dailyProbability: null
  property int selectedHour: -1
  readonly property var slots: Array.from({length:24},function(_,i){var p=hours[i];return typeof p==="number"&&isFinite(p)?Math.max(0,Math.min(100,Math.round(p))):null})
  readonly property var peak: findPeak()
  readonly property string detail: describe()
  readonly property color muted: Qt.rgba(Commons.Color.foreground.r, Commons.Color.foreground.g, Commons.Color.foreground.b, 0.72)
  implicitHeight: content.implicitHeight
  activeFocusOnTab: true
  Accessible.role: Accessible.Button
  Accessible.name: L10n.Strings.t("Hourly rain or snow chance. %1. Use Left and Right to explore hours.").arg(detail)
  Accessible.onPressAction: { forceActiveFocus(); selectedHour=peak?peak.hour:0 }
  onHoursChanged: selectedHour=-1

  function findPeak() {
    var best=null
    for(var i=0;i<24;i++) if(slots[i]!==null && (best===null || slots[i]>best.chance)) best={hour:i,chance:slots[i]}
    return best
  }
  function clock(hour) { return formats ? formats.clockHour(hour) : WeatherModel.clock(hour) }
  function cityClock(value) { return formats ? formats.cityTime(String(value)) : String(value).slice(11,16) }
  function chance(value) { return formats ? formats.number(value) : String(value) }
  function describe() {
    if(selectedHour>=0 && selectedHour<24) {
      var entries=hourDetails[selectedHour]||[];
      if(entries.length && entries[0].clock_gap)return clock(selectedHour)+L10n.Strings.t(" · skipped by clock change");
      if(entries.length) return entries.map(function(entry){return cityClock(entry.start_local)+"–"+cityClock(entry.end_local)+(entries.length>1 || entry.start_offset!==entry.end_offset?" "+WeatherModel.offsetLabel(entry.start_offset)+" / "+WeatherModel.offsetLabel(entry.end_offset):"")+" · "+(entry.probability===null?L10n.Strings.t("no hourly data"):chance(entry.probability)+"% chance")}).join("; ");
      var p=slots[selectedHour]
      return clock(selectedHour)+"–"+clock(selectedHour+1)+" · "+(p===null?L10n.Strings.t("no hourly data"):chance(p)+"% chance")
    }
    if(!peak) return typeof dailyProbability==="number"&&isFinite(dailyProbability)?L10n.Strings.t("Day chance: up to ")+chance(Math.max(0,Math.min(100,Math.round(dailyProbability))))+L10n.Strings.t("% · hourly detail unavailable"):L10n.Strings.t("Hourly rain / snow forecast unavailable")
    if(peak.chance===0) return L10n.Strings.t("Rain / snow chance: 0% in available hours")
    if((hourDetails[peak.hour]||[]).length>1)return L10n.Strings.t("Peak chance: ")+chance(peak.chance)+"% · "+clock(peak.hour)+L10n.Strings.t(" (repeated clock hour)");
    return L10n.Strings.t("Peak chance: ")+chance(peak.chance)+"% · "+clock(peak.hour)+"–"+clock(peak.hour+1)
  }
  readonly property bool rightToLeft: LayoutMirroring.enabled
  function pick(x) {
    var column = Math.max(0, Math.min(23, Math.floor(x / Math.max(1, band.width) * 24)))
    selectedHour = rightToLeft ? 23 - column : column
  }
  function step(delta) { selectedHour=Math.max(0,Math.min(23,(selectedHour<0?(peak?peak.hour:0):selectedHour)+delta)) }
  Keys.onLeftPressed: step(rightToLeft ? 1 : -1)
  Keys.onRightPressed: step(rightToLeft ? -1 : 1)
  Keys.onPressed: function(event) {
    if(event.key===Qt.Key_Home) {selectedHour=0;event.accepted=true}
    else if(event.key===Qt.Key_End) {selectedHour=23;event.accepted=true}
  }

  Rectangle { anchors.fill: parent; anchors.margins: -Commons.Style.space(3); color: "transparent"; border.width: root.activeFocus?1:0; border.color: Commons.Color.accent; radius: Commons.Style.cornerRadius }
  Column {
    id: content
    width: parent.width; spacing: Commons.Style.space(5)
    Item {
      id: band
      objectName: "rain-hour-band"
      width: parent.width; height: Commons.Style.space(10)
      Repeater {
        model: root.slots
        delegate: Rectangle {
          required property var modelData
          required property int index
          objectName: "rain-hour-"+index
          x: (root.rightToLeft ? 23 - index : index)*band.width/24; width: Math.max(0,band.width/24-Commons.Style.space(1)); height: band.height
          radius: Commons.Style.space(1)
          color: modelData===null?"transparent":modelData===0?Qt.rgba(root.muted.r,root.muted.g,root.muted.b,0.12):Qt.rgba(Commons.Color.accent.r,Commons.Color.accent.g,Commons.Color.accent.b,0.2+0.8*modelData/100)
          border.width: modelData===null?1:0
          border.color: Qt.rgba(root.muted.r,root.muted.g,root.muted.b,0.32)
          Rectangle { anchors.fill: parent; color: "transparent"; border.width: root.selectedHour===index?1:0; border.color: Commons.Color.foreground; radius: parent.radius }
          Rectangle { anchors.centerIn: parent; width: 1; height: Commons.Style.space(6); rotation:45; color:root.muted; visible:!!root.hourDetails[index]&&!!root.hourDetails[index].length&&root.hourDetails[index][0].clock_gap===true }
        }
      }
      MouseArea {
        anchors.fill: parent; hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onPositionChanged: function(mouse){root.pick(mouse.x)}
        onClicked: function(mouse){root.pick(mouse.x);root.forceActiveFocus()}
        onExited: if(!root.activeFocus)root.selectedHour=-1
      }
    }
    Item {
      width: parent.width; height: Commons.Style.font.bodySmall+Commons.Style.space(3)
      Repeater {
        model: [0,6,12,18,24]
        delegate: PText {
          required property int modelData
          text: WeatherModel.clock(modelData)
          x: Math.max(0,Math.min(parent.width-width,(root.rightToLeft ? 24 - modelData : modelData)/24*parent.width-width/2))
          color: root.muted; font.pixelSize: Commons.Style.font.bodySmall
        }
      }
    }
    PText { objectName: "rain-hour-detail"; width: parent.width; text: root.detail; color: root.muted; font.pixelSize: Commons.Style.font.bodySmall; wrapMode: Text.WordWrap }
  }
}
