#include <QCheckBox>
#include <QHBoxLayout>
#include <QIcon>
#include <QLabel>
#include <QResizeEvent>
#include <QSlider>
#include <QVBoxLayout>
#include <QVector>
#include <QWidget>

#include <lxqt/ilxqtpanelplugin.h>

#include "config.h"
#include "log.h"
#include "nbfc.h"

#define NBFC_LXQT_TRAY_ICON_FILE DATA_DIR "/tray.ico"

class TrayIconLabel : public QLabel
{
public:
  explicit TrayIconLabel(ILXQtPanel* panel);

  QSize sizeHint() const override;

protected:
  void resizeEvent(QResizeEvent* event) override;

private:
  ILXQtPanel* mPanel;
  QIcon mIcon;
};

class NbfcTray : public QObject, public ILXQtPanelPlugin
{
  Q_OBJECT
public:
  explicit NbfcTray(const ILXQtPanelPluginStartupInfo& startupInfo);
  ~NbfcTray() override;

  QWidget* widget() override { return mIconLabel; }
  QString themeId() const override { return QStringLiteral("NBFC"); }
  ILXQtPanelPlugin::Flags flags() const override { return PreferRightAlignment; }
  void activated(ActivationReason reason) override;
  void realign() override
  {
    // updateGeometry() re-triggers the panel layout, which calls realign()
    // again; without this guard the panel busy-loops at 100% CPU. Only react
    // when the icon size actually changed.
    const int s = panel() ? panel()->iconSize() : 22;
    if (s != mLastIconSize)
    {
      mLastIconSize = s;
      mIconLabel->updateGeometry();
    }
  }

private:
  struct FanControls
  {
    QSlider* slider;
    QCheckBox* toggle;
  };

  void fanSliderChanged(int fan, int speed);
  void fanToggleChanged(int fan, bool active);
  QWidget* createPopup();

  TrayIconLabel* mIconLabel;
  QWidget* mPopup;
  QVector<FanControls> mFans;
  bool mToggleSuppressed;
  int mLastIconSize;
};

class NbfcTrayLibrary : public QObject, public ILXQtPanelPluginLibrary
{
  Q_OBJECT
  Q_PLUGIN_METADATA(IID "lxqt.org/Panel/PluginInterface/3.0")
  Q_INTERFACES(ILXQtPanelPluginLibrary)
public:
  ILXQtPanelPlugin* instance(const ILXQtPanelPluginStartupInfo& startupInfo) const override
  {
    return new NbfcTray(startupInfo);
  }
};

TrayIconLabel::TrayIconLabel(ILXQtPanel* panel) : QLabel(nullptr)
{
  mPanel = panel;
  mIcon = QIcon(NBFC_LXQT_TRAY_ICON_FILE);
  if (mIcon.isNull())
    WARN("Failed to load icon %s", NBFC_LXQT_TRAY_ICON_FILE);
}

QSize TrayIconLabel::sizeHint() const
{
  const int s = mPanel ? mPanel->iconSize() : 22;
  return QSize(s, s);
}

void TrayIconLabel::resizeEvent(QResizeEvent* event)
{
  if (! mIcon.isNull())
    setPixmap(mIcon.pixmap(event->size()));
  QLabel::resizeEvent(event);
}

NbfcTray::NbfcTray(const ILXQtPanelPluginStartupInfo& startupInfo) :
  ILXQtPanelPlugin(startupInfo),
  mPopup(nullptr),
  mToggleSuppressed(false),
  mLastIconSize(-1)
{
  mIconLabel = new TrayIconLabel(panel());
}

NbfcTray::~NbfcTray()
{
  delete mPopup;
}

void NbfcTray::activated(ActivationReason reason)
{
  if (reason != Trigger)
    return;

  // Close the popup if it's open. The popup grab may also have closed it
  // without notifying us, so check visibility, not just the pointer.
  if (mPopup && mPopup->isVisible())
  {
    mPopup->deleteLater();
    mPopup = nullptr;
    return;
  }

  // Create new popup
  mPopup = createPopup();
  if (! mPopup)
  {
    mPopup = nullptr;
    return;
  }

  mPopup->layout()->activate();

  // Position like the xfce4 tray popup: place the window, then show it.
  const QRect pos = calculatePopupWindowPos(mPopup->sizeHint());
  mPopup->move(pos.topLeft());
  willShowWindow(mPopup);
  mPopup->show();
}

void NbfcTray::fanSliderChanged(int fan, int speed)
{
  // The library resolves the daemon socket itself and is not thread-safe;
  // the panel calls us from the GUI thread only.
  // check=false: every slider step sends a request; skipping the daemon's
  // reply validation keeps the drag path fast (fire and forget).
  struct NBFC_Error error;
  if (NBFC_SetFanSpeed(fan, (float) speed, false, &error) != 0)
    WARN("Could not set fan speed: %s", error.message);

  // Deactivating "Auto" emits toggled, which would re-send the same speed
  // via fanToggleChanged. Suppress: the slider change is the only request.
  mToggleSuppressed = true;
  mFans[fan].toggle->setChecked(false);
  mToggleSuppressed = false;
}

void NbfcTray::fanToggleChanged(int fan, bool active)
{
  if (mToggleSuppressed)
    return;

  // -1 selects auto mode (see nbfc.h); the "Auto" checkbox sends -1.
  // check=false: fire and forget, like the slider path.
  struct NBFC_Error error;
  if (NBFC_SetFanSpeed(fan, active ? -1.0f : (float) mFans[fan].slider->value(), false, &error) != 0)
    WARN("Could not set fan speed: %s", error.message);
}

QWidget* NbfcTray::createPopup()
{
  struct NBFC_ServiceInfo info;
  struct NBFC_Error error;

  if (NBFC_GetServiceStatus(&info, &error) != 0)
  {
    WARN("Could not get service status: %s", error.message);
    return nullptr;
  }

  QWidget* popup = nullptr;
  if (info.fan_count > 0)
  {
    QHBoxLayout* layout = new QHBoxLayout;
    layout->setContentsMargins(10, 10, 10, 10);
    layout->setSpacing(12);

    for (int fan_index = 0; fan_index < info.fan_count; ++fan_index)
    {
      const float speed = (float) info.fans[fan_index].requested_speed;
      const bool auto_mode = info.fans[fan_index].auto_mode;

      QWidget* box = new QWidget;
      QVBoxLayout* vlayout = new QVBoxLayout(box);

      QSlider* slider = new QSlider(Qt::Vertical, box);
      slider->setRange(0, 100);
      slider->setValue(speed);
      slider->setMinimumSize(80, 200);

      QCheckBox* toggle = new QCheckBox(QStringLiteral("Auto"), box);
      toggle->setChecked(auto_mode);

      connect(slider, &QSlider::valueChanged, this,
          [this, fan_index](int value) { fanSliderChanged(fan_index, value); });
      connect(toggle, &QCheckBox::toggled, this,
          [this, fan_index](bool active) { fanToggleChanged(fan_index, active); });

      vlayout->addWidget(slider);
      vlayout->addWidget(toggle);
      layout->addWidget(box);

      mFans.append(FanControls{slider, toggle});
    }

    popup = new QWidget(nullptr, Qt::Popup);
    popup->setLayout(layout);
  }

  NBFC_FreeServiceStatus(&info);
  return popup;
}

#include "plugin.moc"