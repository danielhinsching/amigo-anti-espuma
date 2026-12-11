// Chaves públicas do Supabase (podem ficar no front: o banco só responde pelas funções protegidas)
window.AE_CONFIG = {
  url: 'https://etzoimubnufrfqorciew.supabase.co',
  key: 'sb_publishable_kJg3l6w4g9hbIMOUe5P1Pw_8NvGxzI_'
};

window.rpc = async function (fn, args) {
  const r = await fetch(`${AE_CONFIG.url}/rest/v1/rpc/${fn}`, {
    method: 'POST',
    headers: { apikey: AE_CONFIG.key, 'Content-Type': 'application/json' },
    body: JSON.stringify(args)
  });
  const txt = await r.text();
  const data = txt ? JSON.parse(txt) : null;
  if (!r.ok) throw new Error((data && data.message) || 'erro');
  return data;
};
