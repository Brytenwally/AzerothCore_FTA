/*
 * This file is part of the AzerothCore Project. See AUTHORS file for Copyright information
 *
 * This program is free software; you can redistribute it and/or modify
 * it under the terms of the GNU General Public License as published by
 * the Free Software Foundation; either version 2 of the License, or
 * (at your option) any later version.
 *
 * This program is distributed in the hope that it will be useful, but WITHOUT
 * ANY WARRANTY; without even the implied warranty of MERCHANTABILITY or
 * FITNESS FOR A PARTICULAR PURPOSE. See the GNU General Public License for
 * more details.
 *
 * You should have received a copy of the GNU General Public License along
 * with this program. If not, see <http://www.gnu.org/licenses/>.
 */

#ifndef SCRIPT_OBJECT_DATABASE_SCRIPT_H_
#define SCRIPT_OBJECT_DATABASE_SCRIPT_H_

#include "ScriptObject.h"
#include <map>
#include <string>
#include <vector>

enum DatabaseHook
{
    DATABASEHOOK_ON_AFTER_DATABASES_LOADED,
    DATABASEHOOK_ON_AFTER_DATABASE_LOAD_CREATURETEMPLATES,
    DATABASEHOOK_ON_MODULE_DATABASES_LOADING,     // mod-playerbots
    DATABASEHOOK_ON_MODULE_DATABASES_KEEP_ALIVE,  // mod-playerbots
    DATABASEHOOK_ON_MODULE_DATABASES_CLOSING,     // mod-playerbots
    DATABASEHOOK_ON_WARN_ABOUT_SYNC_QUERIES,      // mod-playerbots
    DATABASEHOOK_ON_GET_DB_REVISION,              // mod-playerbots
    DATABASEHOOK_END
};

class DatabaseScript : public ScriptObject
{
protected:

    DatabaseScript(char const* name, std::vector<uint16> enabledHooks = std::vector<uint16>());

public:

    [[nodiscard]] bool IsDatabaseBound() const override { return false; }

    /**
     * @brief Called after all databases are loaded
     *
     * @param updateFlags Update flags from the loader
     */
    virtual void OnAfterDatabasesLoaded(uint32 /*updateFlags*/) { }

    /**
     * @brief Called after all creature template data has been loaded from the database. This hook could be called multiple times, not just at server startup.
     *
     * @param creatureTemplates Pointer to a modifiable vector of creature templates. Indexed by Entry ID.
     */
    virtual void OnAfterDatabaseLoadCreatureTemplates(std::vector<CreatureTemplate*> /*creatureTemplates*/) { }


    // Module-owned databases (mod-playerbots).
    // Called while the worldserver opens its databases; return false to stop the start.
    [[nodiscard]] virtual bool OnModuleDatabasesLoading() { return true; }

    // Called with the core databases' keep-alive ping.
    virtual void OnModuleDatabasesKeepAlive() { }

    // Called when the worldserver closes its databases.
    virtual void OnModuleDatabasesClosing() { }

    // Called on threads where synchronous queries should be reported (map update threads).
    virtual void OnDatabaseWarnAboutSyncQueries(bool /*apply*/) { }

    // Adds "name -> revision" entries for the module's databases to the startup log.
    virtual void OnDatabaseGetDBRevision(std::map<std::string, std::string>& /*revisions*/) { }
};

#endif
