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

#ifndef TELREI_SERVER_LOOKUP_H_
#define TELREI_SERVER_LOOKUP_H_

#include <QObject>
#include <QString>
#include <functional>

// The client only types their domain (for example laaa.telrei.com).
// DNS says which Telrei server that domain lives on:
//  1. SRV record _sips._tcp.<domain>
//  2. CNAME record of <domain>
// The answer must be a host under .telrei.com. There is no built-in server.
// The app then connects to that host by name over TLS.
class TelreiServerLookup {
public:
	using Callback = std::function<void(bool found, QString host, int port)>;

	static constexpr int DefaultPort = 5061;

	// Removes every space, line break and invisible character, wherever it is in the text.
	static QString stripInvisible(const QString &raw);
	static QString clean(const QString &raw);
	static bool allowed(const QString &host);
	static QString serverUri(const QString &host, int port);

	// Main thread. The callback is called once, on the main thread.
	static void find(const QString &domain, QObject *context, Callback callback);

	// Model thread. Checks every Telrei account again, in case a client domain was moved to another
	// server. If DNS does not answer, the account keeps the server it used last time.
	static void refreshAccounts();
};

#endif
