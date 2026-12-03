# -*- coding: utf-8 -*-
"""Compile validated HKO + Skyfield event data into compact Ruby runtime tables.

Outputs (Marshal-free, plain Ruby literal files so they are auditable):
  lunar_months.tsv : one row per synodic month 1900..2100
      jd_start  length_days  lunar_month_no  is_leap
  solar_terms.tsv : ISO_date<TAB>term_index (24 solar terms, HKO days)
  boundary_overrides.tsv : the handful of midnight-edge civil-day decisions where
      the HKO calendar day differs from the naive DE-ephemeris conjunction date,
      recorded explicitly so the service matches HKO exactly.
All dates are Beijing civil calendar (UTC+8).
"""
import json, datetime, os

# Authoritative intermediates produced by the validation pipeline (see README).
SRC = os.environ.get('LUNAR_PARSE_DIR', '/tmp/hko/parse')
OUT = os.path.join(os.path.dirname(__file__), '..', 'lunar_service', 'data')
months = json.load(open(os.path.join(SRC, 'out/hko_months.json')))
sf_nm  = json.load(open(os.path.join(SRC, 'sf421_newmoons.json')))
sf_tr  = json.load(open(os.path.join(SRC, 'sf421_terms.json')))

# Julian day from ISO date (astronomical, integer at noon; civil date -> jd at noon)
def iso_to_jd(s):
    y,m,d = map(int, s.split('-'))
    a = (14-m)//12; yy = y+4800-a; mm = m+12*a-3
    return d + (153*mm+2)//5 + 365*yy + yy//4 - yy//100 + yy//400 - 32045

# ---- lunar month table with lengths from HKO daily continuity ----
# build ordered month starts directly from hko_months (already ordered)
starts = months
# Boundary: HKO tables open on 1901-01-01 already inside the 11th lunar month
# (the 1901 file labels 1901-01-01 as 十一月十一), whose new moon was
# 1900-12-22. Prepend that month so day offsets stay positive and the full
# 1901-01-01..2100-12-31 window resolves without a special case. Its number 11
# is taken directly from the HKO labels; the preceding months lie outside the
# published window and are not needed.
sf_nm_by_date = {r['date']: r for r in sf_nm}
first_jdn = iso_to_jd(starts[0]['date'])
boundary_row = (iso_to_jd('1900-12-22'),
                first_jdn - iso_to_jd('1900-12-22'), 11, 0)
# length = days until next start; last month capped at 2101-01-01 boundary
rows = [boundary_row]
for i, m in enumerate(starts):
    jd0 = iso_to_jd(m['date'])
    if i+1 < len(starts):
        length = iso_to_jd(starts[i+1]['date']) - jd0
    else:
        length = iso_to_jd('2101-01-01') - jd0
    rows.append((jd0, length, m['month'], 1 if m['leap'] else 0))

with open(os.path.join(OUT,'lunar_months.tsv'),'w') as f:
    f.write("# jd_start\tlength\tmonth_no\tis_leap\t# %d months, 1900-12-22..%s\n" %
            (len(rows), starts[-1]['date']))
    for r in rows: f.write("%d\t%d\t%d\t%d\n" % r)

# ---- solar term days (HKO authority) with skyfield exact minute alongside ----
term_idx = {'春分':0,'清明':1,'穀雨':2,'立夏':3,'小滿':4,'芒種':5,'夏至':6,
 '小暑':7,'大暑':8,'立秋':9,'處暑':10,'白露':11,'秋分':12,'寒露':13,'霜降':14,
 '立冬':15,'小雪':16,'大雪':17,'冬至':18,'小寒':19,'大寒':20,'立春':21,'雨水':22,'驚蟄':23}
sf_tr_map = {(r['date'], r['term']): r['cn'][11:16] for r in sf_tr}
# For boundary overrides the HKO day differs from the ephemeris day, so the
# direct (date,name) lookup misses; build a date-only map of ephemeris times
# keyed by term index to recover the exact instant for those rows.
sf_tr_by_date = {r['date']: (r['term'], r['cn'][11:16]) for r in sf_tr}
term_rows = []
with open(os.path.join(SRC, 'out/hko_terms.json')) as _f:
    hko_terms_raw = json.load(_f)
for r in hko_terms_raw:
    name = r['term']
    if name not in term_idx:  # simplified variant
        name = {'谷雨':'穀雨','小满':'小滿','处暑':'處暑','惊蛰':'驚蟄'}.get(name, name)
    idx = term_idx[name]
    exact = sf_tr_map.get((r['d'], name))
    if not exact:
        # boundary override: find the ephemeris event one day either side
        for delta in (-1, 1):
            dd = (datetime.date.fromisoformat(r['d']) + datetime.timedelta(days=delta)).isoformat()
            hit = sf_tr_by_date.get(dd)
            if hit and hit[0] == name:
                exact = hit[1]
                break
    term_rows.append((r['d'], idx, exact or ''))
term_rows.sort()
with open(os.path.join(OUT,'solar_terms.tsv'),'w') as f:
    f.write("# iso_date\tterm_index(0=chunfen..23=jingzhe)\texact_hh:mm_utc+8(skyfield)\n")
    for d, idx, exact in term_rows:
        f.write("%s\t%d\t%s\n" % (d, idx, exact))

# ---- boundary overrides: HKO day vs skyfield conjunction/term day ----
hko_month_dates = {m['date'] for m in months}
overrides_nm = []
sf_nm_by_date = {r['date']: r for r in sf_nm}
for d in sorted(hko_month_dates):
    pass
# find skyfield new moons whose civil date is NOT an HKO month start (the edge cases)
for r in sf_nm:
    if '1901-01-01' <= r['date'] <= '2100-12-31' and r['date'] not in hko_month_dates:
        # nearest HKO month start
        dd = datetime.date.fromisoformat(r['date'])
        cand = min(hko_month_dates, key=lambda x: abs((datetime.date.fromisoformat(x)-dd).days))
        overrides_nm.append((r['date'], r['cn'][11:16], cand))
hko_term_dates = {d for d,_,_ in term_rows}
overrides_tr = []
sf_dates = {r['date']: r for r in sf_tr}
for d in sorted(hko_term_dates):
    if d not in sf_dates:
        dd = datetime.date.fromisoformat(d)
        near = [x for x in sf_dates if abs((datetime.date.fromisoformat(x)-dd).days)==1]
        for x in near: overrides_tr.append((x, sf_dates[x]['cn'][11:16], d))
with open(os.path.join(OUT,'boundary_overrides.tsv'),'w') as f:
    f.write("# type\tephemeris_date\tephemeris_hh:mm\tauthoritative_hko_date\n")
    for ed, tm, hd in overrides_nm: f.write("newmoon\t%s\t%s\t%s\n" % (ed, tm, hd))
    for ed, tm, hd in overrides_tr: f.write("term\t%s\t%s\t%s\n" % (ed, tm, hd))

print("months:", len(rows), "| term rows:", len(term_rows),
      "| nm overrides:", len(overrides_nm), "| term overrides:", len(overrides_tr))
print("files in", OUT)
for fn in sorted(os.listdir(OUT)): print("  ", fn, os.path.getsize(os.path.join(OUT,fn)))
