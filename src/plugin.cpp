#include <QCheckBox>
#include <QHBoxLayout>
#include <QIcon>
#include <QLabel>
#include <QProcess>
#include <QResizeEvent>
#include <QSlider>
#include <QVBoxLayout>
#include <QVector>
#include <QWidget>

#include <lxqt/ilxqtpanelplugin.h>

#include "config.h"
#include "log.h"
#include "service_control.h"

#define NBFC_LXQT_TRAY_MAX_FANS 256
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
  void realign() override { mIconLabel->updateGeometry(); }

private:
  struct FanControls
  {
    QSlider* slider;
    QCheckBox* toggle;
  };

  void fanSliderChanged(int fan, int speed);
  void fanToggleChanged(int fan, bool active);
  QWidget* createPopup();
  void querySocketPath();

  TrayIconLabel* mIconLabel;
  QWidget* mPopup;
  QVector<FanControls> mFans;
  QString mSocketPath;
  bool mToggleSuppressed;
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
  mToggleSuppressed(false)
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
  const QByteArray path = mSocketPath.toLocal8Bit();
  SetFanSpeed(path.constData(), fan, speed);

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

  const QByteArray path = mSocketPath.toLocal8Bit();
  SetFanSpeed(path.constData(), fan, active ? -1.0f : mFans[fan].slider->value());
}

void NbfcTray::querySocketPath()
{
  if (! mSocketPath.isEmpty())
    return;

  QProcess process;
  process.start("nbfc", QStringList() << "show-variable" << "socket_file");
  if (! process.waitForFinished())
    return;

  mSocketPath = QString::fromLocal8Bit(process.readAllStandardOutput()).trimmed();
}

QWidget* NbfcTray::createPopup()
{
  querySocketPath();
  if (mSocketPath.isEmpty())
    return nullptr;

  const QByteArray path = mSocketPath.toLocal8Bit();
  char* buf = nullptr;
  const nx_json* response = nullptr;

  if (ServiceStatus(path.constData(), &response, &buf) != 0)
    return nullptr;

  QWidget* popup = nullptr;
  const nx_json* fans = nx_json_get(response, "Fans");
  if (fans)
  {
    QHBoxLayout* layout = new QHBoxLayout;
    layout->setContentsMargins(10, 10, 10, 10);
    layout->setSpacing(12);

    int fan_index = 0;
    for (const nx_json* fan = fans->val.children.first; fan; fan = fan->next)
    {
      if (fan_index >= NBFC_LXQT_TRAY_MAX_FANS)
      {
        WARN("Daemon reports more than %d fans; ignoring the rest", NBFC_LXQT_TRAY_MAX_FANS);
        break;
      }

      float speed = 100.0f;
      bool auto_mode = false;

      const nx_json* requested_speed_json = nx_json_get(fan, "RequestedSpeed");
      if (requested_speed_json &&
          (requested_speed_json->type == NX_JSON_DOUBLE ||
           requested_speed_json->type == NX_JSON_INTEGER))
        speed = requested_speed_json->type == NX_JSON_INTEGER
          ? requested_speed_json->val.i
          : requested_speed_json->val.dbl;

      const nx_json* auto_mode_json = nx_json_get(fan, "AutoMode");
      if (auto_mode_json && auto_mode_json->type == NX_JSON_BOOL)
        auto_mode = auto_mode_json->val.u;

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
      ++fan_index;
    }

    popup = new QWidget(nullptr, Qt::Popup);
    popup->setLayout(layout);
  }

  free(buf);
  nx_json_free(response);
  return popup;
}

#include "plugin.moc"