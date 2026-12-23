/*
 * Copyright (c) 2010-2024 Belledonne Communications SARL.
 *
 * This file is part of linphone-desktop
 * (see https://www.linphone.org).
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

#include "LoginPage.hpp"
#include <QTimer>

#include "core/App.hpp"

#include "model/account/AccountManager.hpp"
#include "model/telrei/TelreiServerLookup.hpp"

DEFINE_ABSTRACT_OBJECT(LoginPage)

LoginPage::LoginPage(QObject *parent) : QObject(parent) {
	mustBeInMainThread(getClassName());
}

LoginPage::~LoginPage() {
	mustBeInMainThread("~" + getClassName());
}

linphone::RegistrationState LoginPage::getRegistrationState() const {
	// View thread
	return mRegistrationState;
}

void LoginPage::setRegistrationState(linphone::RegistrationState status) {
	// Should be view thread only because of object updates.
	mustBeInMainThread(log().arg(Q_FUNC_INFO));
	if (mRegistrationState != status) {
		mRegistrationState = status;
		emit registrationStateChanged();
	}
}

QString LoginPage::getErrorMessage() const {
	return mErrorMessage;
}

void LoginPage::setErrorMessage(const QString &error) {
	if (mErrorMessage != error) {
		mErrorMessage = error;
		emit errorMessageChanged(error);
	}
}

// Telrei: the client only types the domain, DNS says which server it lives on.
void LoginPage::login(const QString &username,
                      const QString &password,
                      QString displayName,
                      QString domain,
                      LinphoneEnums::TransportType,
                      QString,
                      QString,
                      QString) {
	setErrorMessage("");
	QString user = TelreiServerLookup::stripInvisible(username);
	if (user.startsWith("sips:")) user = user.mid(5);
	else if (user.startsWith("sip:")) user = user.mid(4);
	user = user.section('@', 0, 0);
	const QString pwd = TelreiServerLookup::stripInvisible(password);
	const QString cleanDomain = TelreiServerLookup::clean(domain);
	TelreiServerLookup::find(cleanDomain, this, [=](bool found, QString host, int port) {
		if (!found) {
			//: We could not find that domain. Please check the spelling and your internet connection, or contact support@telrei.com.
			setErrorMessage(tr("telrei_domain_not_found"));
			emit registrationStateChanged();
			return;
		}
		loginOnServer(user, pwd, displayName, cleanDomain, TelreiServerLookup::serverUri(host, port));
	});
}

void LoginPage::loginOnServer(
    const QString &username, const QString &password, QString displayName, QString domain, QString serverUri) {
	App::postModelAsync([=]() {
		// Create on Model thread.
		AccountManager *accountManager = new AccountManager();
		connect(accountManager, &AccountManager::registrationStateChanged, this,
		        [accountManager, this](linphone::RegistrationState state, linphone::Reason reason,
		                               QString message) mutable {
			        // View thread
			        setRegistrationState(state);
			        mBadIds = reason == linphone::Reason::Forbidden;
			        emit reasonChanged();
			        switch (state) {
				        case linphone::RegistrationState::Failed: {
					        if (message.isEmpty())
						        //: Erreur durant la connexion, veuillez vérifier vos paramètres
						        setErrorMessage(tr("default_account_connection_state_error_toast"));
					        else setErrorMessage(message);
					        if (accountManager) {
						        accountManager->deleteLater();
						        accountManager = nullptr;
					        }
					        break;
				        }
				        case linphone::RegistrationState::Ok: {
					        // setErrorMessage("");
					        if (accountManager) {
						        accountManager->deleteLater();
						        accountManager = nullptr;
					        }
					        break;
				        }
				        case linphone::RegistrationState::Cleared: {
					        if (accountManager) {
						        accountManager->deleteLater();
						        accountManager = nullptr;
					        }
					        break;
				        }
				        case linphone::RegistrationState::None:
				        case linphone::RegistrationState::Progress:
				        case linphone::RegistrationState::Refreshing:
					        break;
			        }
		        });

		QString error;
		if (!accountManager->login(username, password, displayName, domain, linphone::TransportType::Tls,
		                           &error, serverUri, serverUri)) {
			setErrorMessage(error);
			emit accountManager->registrationStateChanged(linphone::RegistrationState::None, linphone::Reason::None);
		}
	});
}
