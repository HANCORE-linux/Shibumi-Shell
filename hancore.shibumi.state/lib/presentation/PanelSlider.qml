import QtQuick
import qs.Ui as Ui

// Ui.PanelSlider reserves half a knob at each end. Align the actual
// track to the row and let the knob travel into the panel padding.
Ui.PanelSlider {
  x: -knobSize / 2
  width: parent.width + knobSize
}
