--- The `openaura_two` module: the `tmysql` library the framework and its schemas query the database
-- with, on top of the mysqloo binary module (`require('mysqloo')`). It offers the part of the
-- library OpenAura uses: `tmysql.initialize`, `tmysql.escape` and `tmysql.query` with the
-- `tmysql.QUERY_FLAG_ASSOC` and `tmysql.QUERY_FLAG_LASTID` flags. Values come back as strings,
-- rows as lists of values unless the query asks for rows keyed by column name.
-- ```
-- tmysql.query('SELECT * FROM players WHERE _SteamID = "'..tmysql.escape(steam_id)..'"', function(result)
--   if result and #result > 0 then
--     print(result[1]._SteamName)
--   end
-- end, tmysql.QUERY_FLAG_ASSOC)
-- ```
-- @module [tmysql]
-- @realm [server]

tmysql = {}

--- The flag of `tmysql.query` for rows keyed by column name.
tmysql.QUERY_FLAG_ASSOC = 1

--- The flag of `tmysql.query` that passes the id of the inserted row to the callback.
tmysql.QUERY_FLAG_LASTID = 2

--- The characters `tmysql.escape` puts a backslash before, and what they become, when there is no
-- connection to escape with.
local escape_map = {
  ['\0'] = '\\0',
  ['\n'] = '\\n',
  ['\r'] = '\\r',
  ['\\'] = '\\\\',
  ["'"] = "\\'",
  ['"'] = '\\"',
  ['\26'] = '\\Z'
}

local function is_connected()
  return tmysql.database != nil and tmysql.database:status() == mysqloo.DATABASE_CONNECTED
end

--- Connects to the database and waits until the connection is made. Raises an error when the
-- mysqloo module is missing or the connection fails.
-- @param host [String]
-- @param username [String]
-- @param password [String]
-- @param database_name [String]
-- @param port=3306 [Number]
function tmysql.initialize(host, username, password, database_name, port)
  require('mysqloo')

  local database = mysqloo.connect(host, username, password, database_name, port or 3306)

  database:connect()
  database:wait()

  tmysql.database = database

  if !is_connected() then
    error('[tmysql] Could not connect to the database at '..host..'.')
  end
end

--- Escapes a string for use inside a quoted value of a query.
-- @param text [String]
-- @return [String]
function tmysql.escape(text)
  if is_connected() then
    return tmysql.database:escape(text)
  end

  return (string.gsub(text, '[%z\n\r\\\'"\26]', escape_map))
end

--- Runs a query. The callback receives the rows, true and, with `tmysql.QUERY_FLAG_LASTID`, the id
-- of the inserted row; when the query fails, nil, false and the error. A failure is also reported
-- in the console.
-- @param sql [String]
-- @param callback [Function called with the rows, the success and the last id or error]
-- @param flags=0 [Number the sum of the flags of the query]
function tmysql.query(sql, callback, flags)
  flags = flags or 0

  if !is_connected() then
    MsgN('[tmysql] No database connection for the query: '..sql)

    if callback then
      callback(nil, false, 'No database connection.')
    end

    return
  end

  local query = tmysql.database:query(sql)

  query:setOption(mysqloo.OPTION_INTERPRET_DATA, false)

  if bit.band(flags, tmysql.QUERY_FLAG_ASSOC) == 0 then
    query:setOption(mysqloo.OPTION_NUMERIC_FIELDS, true)
  end

  query.onSuccess = function(_query, rows)
    if !callback then return end

    if bit.band(flags, tmysql.QUERY_FLAG_LASTID) != 0 then
      callback(rows, true, query:lastInsert())
    else
      callback(rows, true)
    end
  end

  query.onError = function(_query, error_message)
    MsgN('[tmysql] '..error_message..' in the query: '..sql)

    if callback then
      callback(nil, false, error_message)
    end
  end

  query:start()
end
