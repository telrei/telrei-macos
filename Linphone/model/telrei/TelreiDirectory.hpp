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

#ifndef TELREI_DIRECTORY_H_
#define TELREI_DIRECTORY_H_

#include <QMap>
#include <QString>
#include <linphone++/linphone.hh>
#include <memory>

// The company directory: every extension of the client's own domain, shown in Contacts.
// The app asks the Telrei server the account is connected to, right after it registers.
// The password is never sent, only a one time SHA-256 made from it (same as the Windows app).
class TelreiDirectory {
public:
	static constexpr const char *ListName = "telrei_directory";

	// Model thread. Call when an account is registered.
	static void onRegistered(const std::shared_ptr<linphone::Core> &core,
	                         const std::shared_ptr<linphone::Account> &account);
	// Model thread. Call when an account is removed: the contacts of a company nobody is signed in to go away.
	static void onAccountRemoved(const std::shared_ptr<linphone::Core> &core);

private:
	// Model thread. The list did not load: try again soon, not after the usual ten minutes.
	static void retry(const QString &key);
	static void apply(const QString &domain, const QMap<QString, QString> &people);
};

#endif
