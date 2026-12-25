/*
 * Telrei company directory.
 *
 * This file is part of Telrei for Mac, a modified version of linphone-desktop.
 *
 * This program is free software: you can redistribute it and/or modify
 * it under the terms of the GNU General Public License as published by
 * the Free Software Foundation, either version 3 of the License, or
 * (at your option) any later version.
 *
 * This program is distributed in the hope that it will be useful,
 * but WITHOUT ANY WARRANTY; without even the implied warranty of
 * MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
 * GNU General Public License for more details.
 *
 * You should have received a copy of the GNU General Public License
 * along with this program. If not, see <http://www.gnu.org/licenses/>.
 */

#include "TelreiDirectory.hpp"
#include "TelreiServerLookup.hpp"

#include <QCoreApplication>
#include <QCryptographicHash>
#include <QDateTime>
#include <QGuiApplication>
#include <QHash>
#include <QJsonArray>
#include <QJsonDocument>
#include <QJsonObject>
#include <QNetworkAccessManager>
#include <QNetworkReply>
#include <QSet>
#include <QTimer>
#include <QUrl>
#include <QWindow>

#include "core/App.hpp"
#include "model/core/CoreModel.hpp"
#include "tool/Utils.hpp"

static const QString DirectoryPath = QStringLiteral("/app/telrei_directory/directory.php");
static constexpr qint64 SecondsBetweenLoads = 20;
static constexpr qint64 PresenceTooOldSeconds = 180;
static const QString RefKeyPrefix = QStringLiteral("telrei-");
static constexpr int LoadTimeoutMs = 10000;

// Only used on the model thread
static QHash<QString, qint64> gLastTries;
static QHash<QString, int> gFailures;
static QHash<QString, LinphoneEnums::Presence> gPresences; // "number@domain", only who is connected
static QHash<QString, qint64> gPresenceTimes;
static QHash<QString, int> gTurns;
static constexpr int FirstRetrySeconds = 30;
static constexpr int MaxRetries = 6;

static QString lower(const std::string &value) {
	return Utils::coreStringToAppString(value).toLower();
}

static QString domainOf(const std::shared_ptr<linphone::Account> &account) {
	auto identity = account->getParams()->getIdentityAddress();
	return identity ? lower(identity->getDomain()) : QString();
}

static QString keyOf(const std::shared_ptr<linphone::Account> &account) {
	auto identity = account->getParams()->getIdentityAddress();
	return identity ? lower(identity->getUsername()) + "@" + lower(identity->getDomain()) : QString();
}

// The app keeps the SIP digest (HA1) instead of the password once it has signed in.
static bool
secretOf(const std::shared_ptr<const linphone::AuthInfo> &authInfo, const QString &domain, QString &secret, QString &kind) {
	secret = Utils::coreStringToAppString(authInfo->getPassword());
	if (!secret.isEmpty()) return true;
	const QString realm = lower(authInfo->getRealm());
	if (!realm.isEmpty() && realm != domain) return false;
	secret = lower(authInfo->getHa1());
	if (secret.size() == 32) kind = "md5";
	else if (secret.size() == 64) kind = "sha256";
	else return false;
	return true;
}

void TelreiDirectory::onRegistered(const std::shared_ptr<linphone::Core> &core,
                                   const std::shared_ptr<linphone::Account> &account) {
	const qint64 now = QDateTime::currentSecsSinceEpoch();
	const QString key = keyOf(account);
	if (gLastTries.contains(key) && qAbs(now - gLastTries.value(key)) < SecondsBetweenLoads) return;
	load(core, account);
}

void TelreiDirectory::load(const std::shared_ptr<linphone::Core> &core,
                           const std::shared_ptr<linphone::Account> &account) {
	auto params = account->getParams();
	auto identity = params->getIdentityAddress();
	auto server = params->getServerAddress();
	if (!identity || !server) return;
	const QString ext = lower(identity->getUsername());
	const QString domain = lower(identity->getDomain());
	const QString host = lower(server->getDomain());
	if (ext.isEmpty() || domain.isEmpty() || !TelreiServerLookup::allowed(host)) return;

	const QString key = ext + "@" + domain;
	const qint64 now = QDateTime::currentSecsSinceEpoch();

	QString secret, kind;
	bool found = false;
	for (const auto &authInfo : core->getAuthInfoList()) {
		if (lower(authInfo->getUsername()) != ext) continue;
		if (lower(authInfo->getDomain()) != domain && lower(authInfo->getRealm()) != domain) continue;
		found = secretOf(authInfo, domain, secret, kind);
		if (found) break;
	}
	if (!found) {
		lWarning() << "[TelreiDirectory] No sign in details found for" << key;
		return;
	}
	gLastTries.insert(key, now);
	++gTurns[key]; // any refresh that was waiting is replaced by this one

	const QString ts = QString::number(now);
	const QByteArray plain = QString(ext + ":" + domain + ":" + ts + ":" + secret).toUtf8();
	const QString token = QString::fromLatin1(QCryptographicHash::hash(plain, QCryptographicHash::Sha256).toHex());
	QString address = "https://" + host + DirectoryPath +
	                  "?v=1&domain=" + QString::fromLatin1(QUrl::toPercentEncoding(domain)) +
	                  "&ext=" + QString::fromLatin1(QUrl::toPercentEncoding(ext)) + "&ts=" + ts + "&token=" + token;
	if (!kind.isEmpty()) address += "&h=" + kind;

	App::postCoreAsync([address, key, domain]() {
		static QNetworkAccessManager *manager = nullptr;
		if (!manager) {
			manager = new QNetworkAccessManager(qApp);
			// Fresh lights as soon as the app is in front again
			QObject::connect(qApp, &QGuiApplication::applicationStateChanged, qApp, [](Qt::ApplicationState state) {
				if (state == Qt::ApplicationActive) App::postModelAsync([]() { onOpened(); });
			});
		}
		QNetworkRequest request(QUrl(address, QUrl::StrictMode));
		request.setAttribute(QNetworkRequest::RedirectPolicyAttribute, QNetworkRequest::ManualRedirectPolicy);
		request.setAttribute(QNetworkRequest::CacheLoadControlAttribute, QNetworkRequest::AlwaysNetwork);
		request.setHeader(QNetworkRequest::UserAgentHeader, "TelreiMac");
		request.setTransferTimeout(LoadTimeoutMs);
		QNetworkReply *reply = manager->get(request);
		QObject::connect(reply, &QNetworkReply::finished, qApp, [reply, key, domain]() {
			reply->deleteLater();
			const int code = reply->attribute(QNetworkRequest::HttpStatusCodeAttribute).toInt();
			const QJsonDocument answer = QJsonDocument::fromJson(reply->readAll());
			if (reply->error() != QNetworkReply::NoError || code != 200 || !answer.object().value("items").isArray()) {
				lWarning() << "[TelreiDirectory] No contacts for" << key << "server answered" << code;
				App::postModelAsync([key]() { retry(key); });
				return;
			}
			QMap<QString, QString> people;
			const QJsonArray items = answer.object().value("items").toArray();
			for (const auto &value : items) {
				const QJsonObject item = value.toObject();
				const QString number = item.value("number").toString().trimmed();
				const QString name = item.value("name").toString().trimmed();
				if (!number.isEmpty()) people.insert(number, name.isEmpty() ? number : name);
			}
			// Missing when the phone system couldn't be asked: the lights then stay as they were
			const bool hasPresences = answer.object().value("presence").isArray();
			QHash<QString, LinphoneEnums::Presence> presences;
			const QJsonArray lights = answer.object().value("presence").toArray();
			for (const auto &value : lights) {
				const QJsonObject item = value.toObject();
				const QString number = item.value("number").toString().trimmed();
				const QString status = item.value("status").toString();
				if (number.isEmpty()) continue;
				if (status == "online") presences.insert(number, LinphoneEnums::Presence::Online);
				else if (status == "phone") presences.insert(number, LinphoneEnums::Presence::DoNotDisturb);
				else if (status == "ring") presences.insert(number, LinphoneEnums::Presence::Busy);
			}
			const int refresh = qBound(30, answer.object().value("refresh").toInt(60), 3600);
			lInfo() << "[TelreiDirectory] Loaded" << people.size() << "contacts and" << lights.size() << "lights for" << key;
			App::postModelAsync([key, domain, people, hasPresences, presences, refresh]() {
				gFailures.remove(key);
				// First the lights, so new contacts start with the right one
				if (hasPresences) applyPresences(domain, presences);
				apply(domain, people);
				scheduleRefresh(key, refresh);
			});
		});
	});
}

void TelreiDirectory::onAccountRemoved(const std::shared_ptr<linphone::Core> &core) {
	QSet<QString> domains;
	for (const auto &account : core->getAccountList())
		domains.insert(domainOf(account));
	for (const QString &key : gLastTries.keys()) {
		if (!domains.contains(key.section('@', 1))) gLastTries.remove(key);
	}
	for (const QString &key : gPresences.keys()) {
		if (!domains.contains(key.section('@', 1))) gPresences.remove(key);
	}
	auto list = core->getFriendListByName(ListName);
	if (!list) return;
	for (const auto &contact : list->getFriends()) {
		auto address = contact->getAddress();
		if (address && domains.contains(lower(address->getDomain()))) continue;
		list->removeFriend(contact);
		emit CoreModel::getInstance()->friendRemoved(contact);
	}
}

void TelreiDirectory::retry(const QString &key) {
	const int failures = gFailures.value(key);
	if (failures >= MaxRetries) {
		gFailures.remove(key);
		return;
	}
	gFailures.insert(key, failures + 1);
	QTimer::singleShot((FirstRetrySeconds << failures) * 1000, CoreModel::getInstance().get(), [key]() { reload(key); });
}

void TelreiDirectory::reload(const QString &key) {
	auto core = CoreModel::getInstance()->getCore();
	if (!core) return;
	for (const auto &account : core->getAccountList()) {
		if (keyOf(account) != key) continue;
		forgetOldPresences(domainOf(account));
		// Not connected right now: onRegistered loads the list again
		if (account->getState() == linphone::RegistrationState::Ok) load(core, account);
		return;
	}
}

// Asks again after the time the server wants, as long as one of the windows is open.
void TelreiDirectory::scheduleRefresh(const QString &key, int seconds) {
	const int turn = ++gTurns[key];
	QTimer::singleShot(seconds * 1000, CoreModel::getInstance().get(), [key, turn]() {
		if (gTurns.value(key) != turn) return;
		App::postCoreAsync([key, turn]() {
			bool open = false;
			for (const QWindow *window : QGuiApplication::topLevelWindows())
				open = open || (window->isVisible() && !(window->windowStates() & Qt::WindowMinimized));
			if (!open) return; // onOpened starts it again
			App::postModelAsync([key, turn]() {
				if (gTurns.value(key) == turn) reload(key);
			});
		});
	});
}

void TelreiDirectory::onOpened() {
	auto core = CoreModel::getInstance()->getCore();
	if (!core) return;
	for (const auto &account : core->getAccountList()) {
		if (!gLastTries.contains(keyOf(account))) continue;
		forgetOldPresences(domainOf(account));
		if (account->getState() == linphone::RegistrationState::Ok) onRegistered(core, account);
	}
}

bool TelreiDirectory::owns(const std::shared_ptr<linphone::Friend> &contact) {
	return contact && Utils::coreStringToAppString(contact->getRefKey()).startsWith(RefKeyPrefix);
}

LinphoneEnums::Presence TelreiDirectory::presenceOf(const std::shared_ptr<linphone::Friend> &contact) {
	if (!owns(contact)) return LinphoneEnums::Presence::Undefined;
	return gPresences.value(Utils::coreStringToAppString(contact->getRefKey()).mid(RefKeyPrefix.size()),
	                        LinphoneEnums::Presence::Undefined);
}

void TelreiDirectory::applyPresences(const QString &domain, const QHash<QString, LinphoneEnums::Presence> &received) {
	gPresenceTimes.insert(domain, QDateTime::currentSecsSinceEpoch());
	QHash<QString, LinphoneEnums::Presence> after;
	for (auto it = gPresences.constBegin(); it != gPresences.constEnd(); ++it)
		if (it.key().section('@', 1) != domain) after.insert(it.key(), it.value());
	for (auto it = received.constBegin(); it != received.constEnd(); ++it)
		after.insert(it.key() + "@" + domain, it.value());
	if (after == gPresences) return;
	gPresences = after;
	emit CoreModel::getInstance()->telreiPresencesChanged();
}

// Never show who was connected a long time ago.
void TelreiDirectory::forgetOldPresences(const QString &domain) {
	if (!gPresenceTimes.contains(domain)) return;
	if (qAbs(QDateTime::currentSecsSinceEpoch() - gPresenceTimes.value(domain)) <= PresenceTooOldSeconds) return;
	applyPresences(domain, {});
	gPresenceTimes.remove(domain);
}

void TelreiDirectory::apply(const QString &domain, const QMap<QString, QString> &people) {
	auto core = CoreModel::getInstance()->getCore();
	if (!core) return;
	// Signed out while the list was loading
	bool signedIn = false;
	for (const auto &account : core->getAccountList())
		signedIn = signedIn || domainOf(account) == domain;
	if (!signedIn) return;

	auto list = core->getFriendListByName(ListName);
	if (!list) {
		list = core->createFriendList();
		list->setDisplayName(ListName);
		list->enableDatabaseStorage(false); // the server has the list, it is loaded again at each start
		core->addFriendList(list);
	}

	QMap<QString, QString> missing = people;
	for (const auto &contact : list->getFriends()) {
		auto address = contact->getAddress();
		if (!address || lower(address->getDomain()) != domain) continue;
		const QString number = Utils::coreStringToAppString(address->getUsername());
		if (missing.contains(number) && missing.value(number) == Utils::coreStringToAppString(contact->getName())) {
			missing.remove(number);
		} else {
			list->removeFriend(contact);
			emit CoreModel::getInstance()->friendRemoved(contact);
		}
	}

	for (auto it = missing.constBegin(); it != missing.constEnd(); ++it) {
		auto address = core->interpretUrl(Utils::appStringToCoreString("sip:" + it.key() + "@" + domain), false);
		if (!address) continue;
		auto contact = core->createFriend();
		contact->setRefKey(Utils::appStringToCoreString(RefKeyPrefix + it.key() + "@" + domain));
		contact->setName(Utils::appStringToCoreString(it.value()));
		contact->enableSubscribes(false);
		contact->setIncSubscribePolicy(linphone::SubscribePolicy::SPDeny);
		contact->addAddress(address);
		if (list->addLocalFriend(contact) == linphone::FriendList::Status::OK)
			emit CoreModel::getInstance()->friendCreated(contact);
	}
}
