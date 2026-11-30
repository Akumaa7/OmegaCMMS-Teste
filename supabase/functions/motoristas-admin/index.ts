import { createClient } from "npm:@supabase/supabase-js@2";
const cors={"Access-Control-Allow-Origin":"*","Access-Control-Allow-Headers":"authorization, apikey, content-type, x-client-info, x-omega-cron-secret","Access-Control-Allow-Methods":"POST, OPTIONS"};
const json=(v:unknown,s=200)=>new Response(JSON.stringify(v),{status:s,headers:{...cors,"Content-Type":"application/json"}});
const rand=(n=24)=>{const b=new Uint8Array(n);crypto.getRandomValues(b);return btoa(String.fromCharCode(...b)).replace(/\+/g,"-").replace(/\//g,"_").replace(/=+$/g,"");};
const email="motoristas@usuarios.omega.invalid";
Deno.serve(async(req)=>{
 if(req.method==="OPTIONS")return new Response("ok",{headers:cors});
 if(req.method!=="POST")return json({error:"Método não permitido."},405);
 const url=Deno.env.get("SUPABASE_URL")!,anon=Deno.env.get("SUPABASE_ANON_KEY")!,key=Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!;
 const admin=createClient(url,key,{auth:{persistSession:false,autoRefreshToken:false}});
 let body:any={};try{body=await req.json()}catch{return json({error:"Solicitação inválida."},400)}
 const action=String(body.action||"");
 const {data:cronSecret}=await admin.rpc("omega_motoristas_get_secret",{p_name:"omega_motoristas_cron_secret"});
 const cronCall=action==="rotate" && !!cronSecret && req.headers.get("x-omega-cron-secret")===cronSecret;
 let actor:any=null;
 if(!cronCall){
  const auth=req.headers.get("Authorization")||"";
  if(!auth.startsWith("Bearer "))return json({error:"Sessão não informada."},401);
  const client=createClient(url,anon,{auth:{persistSession:false,autoRefreshToken:false},global:{headers:{Authorization:auth}}});
  const {data,error}=await client.auth.getUser(auth.slice(7));
  if(error||!data.user)return json({error:"Sessão inválida."},401);
  const {data:row,error:e}=await admin.from("omega_acessos").select("user_id,ativo,pode_gerenciar_usuarios,tipo_perfil,usuario").eq("user_id",data.user.id).maybeSingle();
  if(e||!row?.ativo||!row.pode_gerenciar_usuarios||row.tipo_perfil==="motorista"||row.usuario!=="marcos")return json({error:"Apenas administrador ativo pode consultar ou configurar a senha."},403);
  actor=data.user;
 } else if(action!=="rotate") return json({error:"Não autorizado."},401);
 const generate=async()=>{
  const password=rand(30)+"aA9!";
  const {data:found,error:findErr}=await admin.from("omega_acessos").select("user_id").eq("usuario","motoristas").maybeSingle();
  if(findErr)throw new Error("Falha ao localizar a conta de motoristas.");
  let userId=found?.user_id;
  if(!userId){
   const {data,error}=await admin.auth.admin.createUser({email,password,email_confirm:true,user_metadata:{omega_role:"motorista"}});
   if(error||!data.user)throw new Error("Não foi possível criar a conta de autenticação de motoristas.");
   userId=data.user.id;
   const {error:insertErr}=await admin.from("omega_acessos").insert({user_id:userId,mecanico_id:null,usuario:"motoristas",tipo_perfil:"motorista",pode_gerenciar_usuarios:false,ativo:true});
   if(insertErr){await admin.auth.admin.deleteUser(userId);throw new Error("Não foi possível registrar o perfil de motorista.");}
  } else {
   const {error}=await admin.auth.admin.updateUserById(userId,{password,ban_duration:"none"});
   if(error)throw new Error("Não foi possível renovar a senha no Auth.");
   const {error:accessErr}=await admin.from("omega_acessos").update({ativo:true,tipo_perfil:"motorista",mecanico_id:null,pode_gerenciar_usuarios:false}).eq("user_id",userId);
   if(accessErr)throw new Error("Não foi possível confirmar o perfil de motorista.");
  }
  const {error:secretErr}=await admin.rpc("omega_motoristas_set_secret",{p_name:"omega_motoristas_password",p_secret:password});
  if(secretErr)throw new Error("Senha atualizada, mas falhou o armazenamento seguro. Avise o administrador.");
  const expires=new Date(Date.now()+7*24*60*60*1000).toISOString();
  const {error:cfgErr}=await admin.from("omega_motoristas_config").upsert({singleton:true,user_id:userId,senha_expira_em:expires,atualizado_em:new Date().toISOString()},{onConflict:"singleton"});
  if(cfgErr)throw new Error("Senha salva, mas falhou atualizar a validade.");
  return {userId,expires,password};
 };
 try{
  if(cronCall){const {data:cfg}=await admin.from("omega_motoristas_config").select("senha_expira_em").eq("singleton",true).maybeSingle();if(cfg?.senha_expira_em&&new Date(cfg.senha_expira_em).getTime()>Date.now())return json({success:true,skipped:true,expires_at:cfg.senha_expira_em});}
  if(action==="setup"||action==="rotate"){
   const existing=await admin.from("omega_acessos").select("user_id").eq("usuario","motoristas").maybeSingle();
   const result=await generate();
   if(action==="setup"){
    const cron=rand(40);
    const {error}=await admin.rpc("omega_motoristas_set_secret",{p_name:"omega_motoristas_cron_secret",p_secret:cron});
    if(error)return json({error:"Conta criada, mas não foi possível configurar o agendamento. Contate o administrador."},500);
    return json({success:true,password:result.password,expires_at:result.expires,username:"motoristas",schedule:"A configuração do agendamento será verificada pelo servidor."});
   }
   return json({success:true,...(cronCall?{}:{password:result.password}),expires_at:result.expires});
  }
  if(action==="status"){
   const {data:cfg}=await admin.from("omega_motoristas_config").select("senha_expira_em,atualizado_em,user_id").eq("singleton",true).maybeSingle();
   const {data:user}=await admin.from("omega_acessos").select("ativo").eq("usuario","motoristas").maybeSingle();
   const {data:secret}=await admin.rpc("omega_motoristas_get_secret",{p_name:"omega_motoristas_password"});
   return json({exists:!!cfg&&!!secret,active:!!user?.ativo,expires_at:cfg?.senha_expira_em||null,password:secret||null});
  }
  if(action==="rotate_now"){
   const result=await generate();return json({success:true,password:result.password,expires_at:result.expires});
  }
  return json({error:"Ação desconhecida."},400);
 }catch(e){return json({error:e instanceof Error?e.message:"Erro interno."},500)}
});