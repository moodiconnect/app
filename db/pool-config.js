// Shared PostgreSQL connection settings (works for local Postgres, Supabase, Render, etc.).
// PG_SSL=true            -> use TLS and verify the server certificate
// PG_SSL_CA              -> optional PEM text of the provider's CA certificate (Supabase: download it from Database settings)
// PG_SSL_REJECT_UNAUTHORIZED=false -> LAST RESORT only: encrypt but do not verify the certificate
module.exports=function poolConfig(){
  const o={connectionString:process.env.DATABASE_URL};
  if(process.env.PG_SSL==='true'){
    o.ssl={rejectUnauthorized:process.env.PG_SSL_REJECT_UNAUTHORIZED!=='false'};
    if(process.env.PG_SSL_CA)o.ssl.ca=process.env.PG_SSL_CA.replace(/\\n/g,'\n');
  }
  return o;
};
