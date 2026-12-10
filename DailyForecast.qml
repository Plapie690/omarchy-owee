import QtQuick
import qs.Commons as Commons
import qs.Ui as Ui
import "WeatherModel.js" as WeatherModel
import "i18n" as L10n

ForecastSurface {
  id: root
  property var formats: null
  property var daily: null
  property var hourly: null
  property string unit: "C"
  property bool stale: false
  property string currentDate: ""
  property bool showAll: false
  readonly property var days: makeDays()
  readonly property var rainByDay: WeatherModel.rainHours(hourly)
  readonly property var detailsByDay: WeatherModel.rainDetails(hourly)
  readonly property color muted: Qt.rgba(Commons.Color.foreground.r, Commons.Color.foreground.g, Commons.Color.foreground.b, 0.72)
  spacing: Commons.Style.space(6)
  function displayNumber(value) { return formats ? formats.number(value) : String(value) }
  function numeric(v) { return typeof v === "number" && isFinite(v) }
  function temperature(v) { return numeric(v) ? Math.round(unit === "F" ? v*9/5+32 : v) : null }
  function makeDays() {
    if (!daily || !daily.time) return []
    var rows=[]
    for (var i=0;i<Math.min(10,daily.time.length);i++) {
      var stamp=String(daily.time[i])
      var low=temperature(daily.temperature_2m_min ? daily.temperature_2m_min[i] : null)
      var high=temperature(daily.temperature_2m_max ? daily.temperature_2m_max[i] : null)
      var probability=daily.precipitation_probability_max ? daily.precipitation_probability_max[i] : null
      var label=L10n.Strings.t(WeatherModel.dayLabel(stamp, currentDate || daily.time[0], stale))
      if(formats && label!==L10n.Strings.t("Today") && label!==L10n.Strings.t("Tomorrow"))label=formats.day(stamp)
      rows.push({label:label,
        code:daily.weather_code ? daily.weather_code[i] : null,
        low:low,high:high,probability:numeric(probability)?Math.max(0,Math.min(100,Math.round(probability))):null,
        hours:rainByDay[stamp]||[], details:detailsByDay[stamp]||[]})
    }
    return rows
  }
  PText { text: L10n.Strings.t("Daily forecast"); font.pixelSize: Commons.Style.font.subtitle; font.bold: true }
  PText { width: parent.width; text: L10n.Strings.t("Rain / snow chance by hour · city local time"); color: root.muted; font.pixelSize: Commons.Style.font.bodySmall; wrapMode: Text.WordWrap }
  PText { width: parent.width; text: L10n.Strings.t("Brighter blue = higher chance · grey = 0% · outline = no data"); color: root.muted; font.pixelSize: Commons.Style.font.bodySmall; wrapMode: Text.WordWrap }
  PText { width: parent.width; visible: !root.days.length; text: L10n.Strings.t("Daily forecast unavailable"); color: root.muted; font.pixelSize: Commons.Style.font.body }
  Repeater {
    model: root.showAll ? root.days : root.days.slice(0,5)
    delegate: Rectangle {
      required property var modelData
      required property int index
      width: parent.width; height: dayContent.implicitHeight+Commons.Style.space(20)
      color: "transparent"
      Accessible.role: Accessible.StaticText
      Accessible.name: modelData.label + ", " + L10n.Strings.t(WeatherModel.description(modelData.code)) + L10n.Strings.t(", low ") + (modelData.low===null?L10n.Strings.t("unavailable"):root.displayNumber(modelData.low)+L10n.Strings.t(" degrees ")+root.unit) + L10n.Strings.t(", high ") + (modelData.high===null?L10n.Strings.t("unavailable"):root.displayNumber(modelData.high)+L10n.Strings.t(" degrees ")+root.unit) + ", " + dayRain.detail
      Column {
        id: dayContent
        x: Commons.Style.space(8); y: Commons.Style.space(10)
        width: parent.width-Commons.Style.space(16); spacing: Commons.Style.space(9)
        Item {
          width: parent.width; height: Commons.Style.space(22)
          WeatherMark { width: 24; height: 24; scale: Commons.Style.space(19)/24; transformOrigin: Item.Left; anchors.verticalCenter: parent.verticalCenter; code: modelData.code }
          PText { x: Commons.Style.space(29); width: parent.width-x; anchors.verticalCenter: parent.verticalCenter; text: modelData.label+" · "+L10n.Strings.t(WeatherModel.description(modelData.code)); font.pixelSize: Commons.Style.font.body; font.bold: true; elide: Text.ElideRight }
        }
        Item {
          width: parent.width; height: Math.max(lowLabel.implicitHeight, highLabel.implicitHeight)
          PText { id: lowLabel; anchors.left: parent.left; text: L10n.Strings.t("Low ")+(modelData.low===null?"—":(root.formats?root.formats.number(modelData.low):modelData.low)+"°"+root.unit); color: root.muted; font.pixelSize: Commons.Style.font.body }
          PText { id: highLabel; anchors.right: parent.right; text: L10n.Strings.t("High ")+(modelData.high===null?"—":(root.formats?root.formats.number(modelData.high):modelData.high)+"°"+root.unit); font.pixelSize: Commons.Style.font.body; font.bold: true }
        }
        RainTimeline { id: dayRain; objectName: "daily-rain-"+index; width: parent.width; formats:root.formats; hours: modelData.hours; hourDetails: modelData.details; dailyProbability: modelData.probability }
      }
      Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: 1; color: root.muted; opacity: 0.12 }
    }
  }
  PText { width: parent.width; visible: root.days.length>0; text: L10n.Strings.t("Hover, click or use arrow keys for an exact hour and its chance of rain / snow."); color: root.muted; font.pixelSize: Commons.Style.font.bodySmall; wrapMode: Text.WordWrap }
  Ui.Button { objectName: "daily-expand"; visible: root.days.length>5; text: root.showAll?L10n.Strings.t("Collapse"):L10n.Strings.t("Show %1 days").arg(root.days.length); focusable: true; fontSize: Commons.Style.font.bodySmall; onClicked: root.showAll=!root.showAll }
}
