/*
 * Telrei server lookup.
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

#include "TelreiServerLookup.hpp"

#include <QCoreApplication>
#include <QDnsLookup>
#include <QSet>
#include <QTimer>

#include "core/App.hpp"
#include "model/core/CoreModel.hpp"
#include "model/tool/ToolModel.hpp"
#include "tool/Utils.hpp"

static const QString AllowedSuffix = QStringLiteral(".telrei.com");
static constexpr int LookupTimeoutMs = 4000;

QString TelreiServerLookup::stripInvisible(const QString &raw) {
	QString value;
	value.reserve(raw.size());
	for (const QChar &c : raw) {
		const auto category = c.category();
		if (c.isSpace() || category == QChar::Other_Format || category == QChar::Other_Control ||
		    c.unicode() == 0x2800 || c.unicode() == 0x3164)
			continue;
		value.append(c);
	}
	return value;
}

QString TelreiServerLookup::clean(const QString &raw) {
	QString value = stripInvisible(raw).toLower();
	if (value.startsWith("sips:")) value = value.mid(5);
	if (value.startsWith("sip:")) value = value.mid(4);
	if (value.contains('@')) value = value.section('@', 1);
	if (value.contains(':')) value = value.section(':', 0, 0);
	while (value.endsWith('.'))
		value.chop(1);
	return value;
}

bool TelreiServerLookup::allowed(const QString &host) {
	return host.endsWith(AllowedSuffix) && host.size() > AllowedSuffix.size();
}

QString TelreiServerLookup::serverUri(const QString &host, int port) {
	return QStringLiteral("sip:%1:%2;transport=tls").arg(host).arg(port);
}

static QString cleanHost(QString host) {
	host = host.toLower();
	while (host.endsWith('.'))
		host.chop(1);
	return host;
}

// Runs one DNS question and always calls done, even when the network never answers.
static void
query(QDnsLookup::Type type, const QString &name, QObject *context, std::function<void(const QDnsLookup &)> done) {
	auto lookup = new QDnsLookup(type, name, context);
	QObject::connect(lookup, &QDnsLookup::finished, context, [lookup, done]() {
		if (lookup->property("telreiDone").toBool()) return;
		lookup->setProperty("telreiDone", true);
		done(*lookup);
		lookup->deleteLater();
	});
	QTimer::singleShot(LookupTimeoutMs, lookup, [lookup]() { lookup->abort(); });
	lookup->lookup();
}

void TelreiServerLookup::find(const QString &domainRaw, QObject *context, Callback callback) {
	const QString domain = clean(domainRaw);
	if (domain.isEmpty() || !domain.contains('.')) {
		callback(false, QString(), 0);
		return;
	}
	query(QDnsLookup::SRV, "_sips._tcp." + domain, context, [domain, context, callback](const QDnsLookup &srv) {
		// Qt already sorts these records by priority and weight
		for (const auto &record : srv.serviceRecords()) {
			const QString host = cleanHost(record.target());
			if (!allowed(host)) continue;
			const int port = record.port() > 0 ? record.port() : DefaultPort;
			lInfo() << "[TelreiServerLookup] SRV record for" << domain << "names server" << host << port;
			callback(true, host, port);
			return;
		}
		query(QDnsLookup::CNAME, domain, context, [domain, callback](const QDnsLookup &cname) {
			for (const auto &record : cname.canonicalNameRecords()) {
				const QString host = cleanHost(record.value());
				if (!allowed(host)) continue;
				lInfo() << "[TelreiServerLookup] CNAME record for" << domain << "names server" << host;
				callback(true, host, DefaultPort);
				return;
			}
			lWarning() << "[TelreiServerLookup] DNS names no Telrei server for" << domain;
			callback(false, QString(), 0);
		});
	});
}

void TelreiServerLookup::refreshAccounts() {
	QSet<QString> domains;
	for (const auto &account : CoreModel::getInstance()->getCore()->getAccountList()) {
		auto params = account->getParams();
		auto server = params->getServerAddress();
		if (!server || !allowed(Utils::coreStringToAppString(server->getDomain()).toLower())) continue;
		const QString domain = Utils::coreStringToAppString(params->getDomain()).toLower();
		if (!domain.isEmpty()) domains.insert(domain);
	}
	for (const QString &domain : domains) {
		App::postCoreAsync([domain]() {
			find(domain, qApp, [domain](bool found, QString host, int port) {
				if (!found) return;
				App::postModelAsync([domain, host, port]() {
					for (const auto &account : CoreModel::getInstance()->getCore()->getAccountList()) {
						auto params = account->getParams();
						if (Utils::coreStringToAppString(params->getDomain()).toLower() != domain) continue;
						auto current = params->getServerAddress();
						if (!current) continue;
						const QString currentHost = Utils::coreStringToAppString(current->getDomain()).toLower();
						if (!allowed(currentHost) || (currentHost == host && current->getPort() == port)) continue;
						auto address = ToolModel::interpretUrl(serverUri(host, port));
						if (!address) continue;
						lInfo() << "[TelreiServerLookup]" << domain << "moved from" << currentHost << "to" << host;
						auto newParams = params->clone();
						newParams->setServerAddress(address);
						newParams->setRoutesAddresses({address});
						account->setParams(newParams);
					}
				});
			});
		});
	}
}
