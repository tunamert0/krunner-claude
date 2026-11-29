// SPDX-License-Identifier: GPL-3.0-or-later
// Settings page for the Claude KRunner plugin (System Settings > Plasma Search > Claude > Configure).
// Writes ~/.config/krunner-clauderc, which the Python runner reads before every use.

#include <KCModule>
#include <KConfig>
#include <KConfigGroup>
#include <KPluginFactory>

#include <QComboBox>
#include <QDir>
#include <QDoubleSpinBox>
#include <QFileDialog>
#include <QFormLayout>
#include <QHBoxLayout>
#include <QLabel>
#include <QLineEdit>
#include <QPushButton>
#include <QVBoxLayout>

namespace
{
const QString kMode = QStringLiteral("chat");
const QString kSendTimes = QStringLiteral("1.4,2.4,3.6,5.0");
const double kColdStart = 10.0;
const QString kCodeFolder = QStringLiteral("~/Documents/Claude");
const QString kPermission = QStringLiteral("acceptEdits");

QString toTilde(const QString &path)
{
    const QString home = QDir::homePath();
    if (path == home) {
        return QStringLiteral("~");
    }
    if (path.startsWith(home + QLatin1Char('/'))) {
        return QLatin1Char('~') + path.mid(home.size());
    }
    return path;
}

QString fromTilde(const QString &path)
{
    if (path == QLatin1String("~")) {
        return QDir::homePath();
    }
    if (path.startsWith(QLatin1String("~/"))) {
        return QDir::homePath() + path.mid(1);
    }
    return path;
}

QLabel *hint(const QString &text, QWidget *parent)
{
    auto label = new QLabel(text, parent);
    label->setWordWrap(true);
    label->setEnabled(false); // greyed-out help text, like other KDE settings pages
    return label;
}
}

class ClaudeRunnerConfig : public KCModule
{
    Q_OBJECT
public:
    ClaudeRunnerConfig(QObject *parent, const KPluginMetaData &data)
        : KCModule(parent, data)
        , m_config(QStringLiteral("krunner-clauderc"))
    {
        auto outer = new QVBoxLayout(widget());
        auto form = new QFormLayout;
        form->setFieldGrowthPolicy(QFormLayout::AllNonFixedFieldsGrow); // let hint text use the full width
        outer->addLayout(form);

        // Mode
        m_mode = new QComboBox(widget());
        m_mode->addItem(QStringLiteral("Chat: new Chat, sent automatically"), QStringLiteral("chat"));
        m_mode->addItem(QStringLiteral("Code: runs on the chosen model, opens in the Code tab"), QStringLiteral("code"));
        form->addRow(QStringLiteral("Mode:"), m_mode);
        form->addRow(QString(),
                     hint(QStringLiteral("Default: Chat. In Chat mode the model is whatever Chat last used; "
                                         "only Code mode can pick Opus / Sonnet / Haiku (clo / cls / clh)."),
                          widget()));

        // Chat send timing
        m_sendTimes = new QLineEdit(widget());
        m_sendTimes->setPlaceholderText(kSendTimes);
        form->addRow(QStringLiteral("Chat: press Enter at (s):"), m_sendTimes);
        form->addRow(QString(),
                     hint(QStringLiteral("Default: %1\nSeconds after the Chat opens, comma-separated. The app ignores "
                                         "Enter for about 1.3 s after a prompt arrives, and pressing it too early "
                                         "restarts that wait, so keep presses about a second apart.")
                              .arg(kSendTimes),
                          widget()));

        m_coldStart = new QDoubleSpinBox(widget());
        m_coldStart->setRange(0, 120);
        m_coldStart->setDecimals(1);
        m_coldStart->setSingleStep(0.5);
        m_coldStart->setSuffix(QStringLiteral(" s"));
        form->addRow(QStringLiteral("Chat: extra wait if app is closed:"), m_coldStart);
        form->addRow(QString(), hint(QStringLiteral("Default: 10 s. Time for the Claude app to start before sending."), widget()));

        // Code folder
        m_folder = new QLineEdit(widget());
        m_folder->setPlaceholderText(kCodeFolder);
        auto browse = new QPushButton(QStringLiteral("Browse…"), widget());
        auto folderRow = new QHBoxLayout;
        folderRow->addWidget(m_folder);
        folderRow->addWidget(browse);
        form->addRow(QStringLiteral("Code: working folder:"), folderRow);
        form->addRow(QString(), hint(QStringLiteral("Default: %1").arg(kCodeFolder), widget()));
        m_browse = browse;

        // Code permission mode
        m_permission = new QComboBox(widget());
        m_permission->addItem(QStringLiteral("Allow file edits in the folder, no commands"), QStringLiteral("acceptEdits"));
        m_permission->addItem(QStringLiteral("Read only: no edits, no commands"), QStringLiteral("default"));
        m_permission->addItem(QStringLiteral("Plan only: describe, change nothing"), QStringLiteral("plan"));
        form->addRow(QStringLiteral("Code: Claude may:"), m_permission);
        form->addRow(QString(),
                     hint(QStringLiteral("Default: allow file edits. Nobody is there to approve requests, "
                                         "so anything not allowed here is refused."),
                          widget()));
        outer->addStretch();

        connect(m_mode, &QComboBox::currentIndexChanged, this, &ClaudeRunnerConfig::changed);
        connect(m_sendTimes, &QLineEdit::textChanged, this, &ClaudeRunnerConfig::changed);
        connect(m_coldStart, &QDoubleSpinBox::valueChanged, this, &ClaudeRunnerConfig::changed);
        connect(m_folder, &QLineEdit::textChanged, this, &ClaudeRunnerConfig::changed);
        connect(m_permission, &QComboBox::currentIndexChanged, this, &ClaudeRunnerConfig::changed);
        connect(browse, &QPushButton::clicked, this, [this] {
            const QString start = fromTilde(m_folder->text().isEmpty() ? kCodeFolder : m_folder->text());
            const QString dir = QFileDialog::getExistingDirectory(widget(), QStringLiteral("Code mode working folder"), start);
            if (!dir.isEmpty()) {
                m_folder->setText(toTilde(dir));
            }
        });
    }

    void load() override
    {
        m_config.reparseConfiguration();
        const KConfigGroup g(&m_config, QStringLiteral("General"));
        setCombo(m_mode, g.readEntry("Mode", kMode));
        const QString times = g.readEntry("SendTimes", kSendTimes);
        m_sendTimes->setText(times == kSendTimes ? QString() : times);
        m_coldStart->setValue(g.readEntry("ColdStartDelay", kColdStart));
        const QString folder = g.readEntry("CodeFolder", kCodeFolder);
        m_folder->setText(folder == kCodeFolder ? QString() : folder);
        setCombo(m_permission, g.readEntry("PermissionMode", kPermission));
        KCModule::load();
        changed();
        setNeedsSave(false);
    }

    void save() override
    {
        KConfigGroup g(&m_config, QStringLiteral("General"));
        g.writeEntry("Mode", m_mode->currentData().toString());
        g.writeEntry("SendTimes", sendTimes());
        g.writeEntry("ColdStartDelay", m_coldStart->value());
        g.writeEntry("CodeFolder", folder());
        g.writeEntry("PermissionMode", m_permission->currentData().toString());
        m_config.sync();
        KCModule::save();
    }

    void defaults() override
    {
        setCombo(m_mode, kMode);
        m_sendTimes->clear();
        m_coldStart->setValue(kColdStart);
        m_folder->clear();
        setCombo(m_permission, kPermission);
        KCModule::defaults();
        changed();
    }

private:
    void changed()
    {
        const bool code = m_mode->currentData().toString() == QLatin1String("code");
        m_sendTimes->setEnabled(!code);
        m_coldStart->setEnabled(!code);
        m_folder->setEnabled(code);
        m_browse->setEnabled(code);
        m_permission->setEnabled(code);
        setNeedsSave(true);
        setRepresentsDefaults(m_mode->currentData().toString() == kMode && sendTimes() == kSendTimes
                              && qFuzzyCompare(m_coldStart->value(), kColdStart) && folder() == kCodeFolder
                              && m_permission->currentData().toString() == kPermission);
    }

    QString sendTimes() const
    {
        const QString t = m_sendTimes->text().simplified().remove(QLatin1Char(' '));
        return t.isEmpty() ? kSendTimes : t;
    }

    QString folder() const
    {
        const QString f = m_folder->text().trimmed();
        return f.isEmpty() ? kCodeFolder : f;
    }

    static void setCombo(QComboBox *box, const QString &value)
    {
        const int i = box->findData(value);
        box->setCurrentIndex(i < 0 ? 0 : i);
    }

    KConfig m_config;
    QComboBox *m_mode;
    QLineEdit *m_sendTimes;
    QDoubleSpinBox *m_coldStart;
    QLineEdit *m_folder;
    QPushButton *m_browse;
    QComboBox *m_permission;
};

K_PLUGIN_CLASS_WITH_JSON(ClaudeRunnerConfig, "kcm_krunner_claude.json")

#include "kcm_krunner_claude.moc"
