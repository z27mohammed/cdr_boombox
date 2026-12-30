-- The only gate for addresses. What does not pass here never reaches a page.
Address = {}

--- A public host name in small letters: no numbers instead of a name, no port, no user, nothing local
function Address.Host(host)
    if type(host) ~= 'string' or #host > 253 then return end
    host = host:lower()
    if host:find('[^a-z0-9%.%-]') or host:find('%.%.') or host:find('^[%.%-]') or host:find('[%.%-]$') then return end
    local last = host:match('%.([a-z][a-z0-9%-]*)$') -- a name that ends in digits is an IP address
    if not last or last == 'local' or last == 'localhost' or last == 'internal' or last == 'lan' or last == 'home' or last == 'arpa' then return end
    return host
end

--- @param hosts table<string, true>? allowed hosts, nil = any public one (addresses from config.lua)
--- @param ports boolean? true = a port may stand behind the host (stations from config.lua)
--- @return string? url clean address, or nil and why: 'err_link', 'err_host'
function Address.Check(url, hosts, max, ports)
    if type(url) ~= 'string' or #url > (max or 300) then return nil, 'err_link' end
    if url:find('[^%w%-%._~:/%?#@!%$&\'%(%)%*%+,;=%%]') then return nil, 'err_link' end -- only what an address is made of: no blanks, no quotes, no backslash
    local host, rest = url:match('^[hH][tT][tT][pP][sS]://([^/%?#]+)(.*)$')
    if not host then return nil, 'err_link' end
    local port = ''
    local name, n = host:match('^(.+):(%d+)$')
    if ports and name then
        n = #n <= 5 and math.tointeger(tonumber(n)) or 0
        if n < 1 or n > 65535 then return nil, 'err_link' end
        host, port = name, n ~= 443 and (':%d'):format(n) or ''
    end
    host = Address.Host(host)
    if not host then return nil, 'err_link' end
    if hosts and not hosts[host] then return nil, 'err_host' end
    rest = rest:gsub('#.*$', '')
    if rest:sub(1, 1) ~= '/' then rest = '/' .. rest end
    return 'https://' .. host .. port .. rest
end
