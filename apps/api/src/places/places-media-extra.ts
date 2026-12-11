import type { PlaceMediaInput } from './places.types.js';
import type { MediaDiagnostics } from './places-media-diagnostics.js';
import { buildWikipediaNameSearchUrl } from './places-wikipedia-search.js';
import { buildWikipediaUrl, parseWikipediaResponse } from './places-wikipedia.js';
import { buildWikidataNameSearchUrl, buildWikidataCandidatesUrl } from './places-wikidata.js';
import { buildWikimediaUrl, buildWikimediaCategoryUrl, parseWikimediaResponse } from './places-wikimedia.js';
import type { WikimediaPhoto } from './places-wikimedia.js';

export type Client = { getJson(url: URL): Promise<unknown> };
export const record = (v: unknown): Record<string, unknown> => v && typeof v === 'object' && !Array.isArray(v) ? v as Record<string, unknown> : {};
export const items = (v: unknown): unknown[] => Array.isArray(v) ? v : [];
export const str = (v: unknown): string => typeof v === 'string' ? v.trim() : '';
const translations: Record<string, string> = { muzesi:'museum', muze:'museum', museums:'museum', medresesi:'madrasa', medrese:'madrasa', madrasah:'madrasa', madrassah:'madrasa', kalesi:'castle', kale:'castle', camii:'mosque', camisi:'mosque', cami:'mosque', aniti:'monument', sarayi:'palace', saray:'palace', kosku:'pavilion', archeological:'archaeology', archaeological:'archaeology', arkeoloji:'archaeology', tarihi:'history', tarih:'history', historical:'history', sehir:'city', evi:'house', sahip:'sahib', egitim:'education', il:'province', sergi:'exhibition', salonu:'hall', sehitligi:'memorial', mezar:'tomb', anitlari:'monument', velespit:'bicycle', bisiklet:'bicycle', savasi:'war', harbi:'war', merkezi:'center', centre:'center', garden:'bahce', gardens:'bahce', mevlanâ:'mevlana', alaeddin:'alaaddin' };
const generic = new Set(['history','city','archaeology','turkey','turkiye','museum','madrasa','castle','mosque','monument','palace','pavilion','house','building','center','education','province','exhibition','hall','memorial','tomb','war','bicycle','bahce']);
const kinds = new Set(['museum','madrasa','castle','mosque','monument','palace','pavilion','house','center','memorial','hall']);
const negative = new Set(['map','drawing','painting','coin','diagram','illustration','decoration','reconstruction','logo','stamp','portrait','poster','floorplan','harita','cizim','tablo','minyatur','plan','model']);
function fold(s:string):string { return s.normalize('NFKD').toLowerCase().replace(/\p{M}/gu,'').replace(/ı/g,'i').replace(/[’']/g,''); }
function rawWords(s:string):string[] { return fold(s).split(/[^\p{L}\p{N}]+/u).filter(w=>w.length>1 && !/^\d/.test(w) && !['of','the','and','ve','file','category','jpg','jpeg','png','webp','in','at','de','der','turkey','turkiye'].includes(w)); }
export function tokens(s:string):string[] {return [...new Set(rawWords(s).map(w=>translations[w]??w))];}
function distinct(s:string):string[]{return tokens(s).filter(w=>!generic.has(w));}
function equal(a:string[],b:string[]):boolean {return a.length===b.length&&a.every(v=>b.includes(v));}
function kindsOf(s:string):string[]{return tokens(s).filter(w=>kinds.has(w));}
function usable(s:string):boolean {return distinct(s).some(w=>w.length>=4)&&tokens(s).length>=2;}
export function nameMatches(name:string,candidate:string,distance:number):boolean {
  if(!Number.isFinite(distance)||distance<0||distance>1000||!usable(name))return false;
  const a=tokens(name), b=tokens(candidate), da=distinct(name), db=distinct(candidate), ka=kindsOf(name), kb=kindsOf(candidate);
  if(equal(a,b))return true;
  // Museum and madrasa are interchangeable only at the same site, not across a city.
  if(distance<=200&&equal(a.filter(w=>!kinds.has(w)),b.filter(w=>!kinds.has(w)))&&ka.length===1&&kb.length===1&&ka[0]!==kb[0]&&['museum','madrasa'].includes(ka[0])&&['museum','madrasa'].includes(kb[0]))return true;
  // A title can include a city qualifier or extra descriptive words; never accept a different named person/place.
  const withoutQualifier=tokens(candidate.replace(/\([^)]*\)/g,''));
  if(equal(a,withoutQualifier))return true;
  if(distance<=100&&da.length>=2&&a.filter(w=>!kinds.has(w)).every(w=>b.includes(w))&&ka.some(w=>kb.includes(w))&&b.length<=a.length+2)return true;
  return false;
}
export function queryVariants(name:string,lang:'tr'|'en'):string[] {
  const clean=name.replace(/\s+\d+[A-Z]{1,3}$/i,'').replace(/\s+/g,' ').trim();
  const words=rawWords(clean); const english=words.map(w=>translations[w]??w).join(' ');
  const alias=clean.replace(/m[uü]zesi/giu,'Medresesi').replace(/\bSahib\b/giu,'Sahip');
  const nameVariants=lang==='tr'?[clean,alias]:[english,english.replace(/museum/g,'madrasa')];
  return [...new Set(nameVariants.filter(v=>v.length>=4&&v.length<=180))].slice(0,2);
}
export function distance(lat:number,lon:number,x:unknown,y:unknown):number {if(typeof x!=='number'||typeof y!=='number'||!Number.isFinite(x)||!Number.isFinite(y)||Math.abs(x)>90||Math.abs(y)>180)return Infinity;const rad=Math.PI/180;const h=Math.sin((x-lat)*rad/2)**2+Math.cos(lat*rad)*Math.cos(x*rad)*Math.sin((y-lon)*rad/2)**2;return 12742000*Math.asin(Math.sqrt(Math.min(1,h)));}
function coordinatesValid(lat:unknown,lon:unknown):lat is number {return typeof lat==='number'&&typeof lon==='number'&&Number.isFinite(lat)&&Number.isFinite(lon)&&Math.abs(lat)<=90&&Math.abs(lon)<=180;}
function api(host:string, params:Record<string,string>):URL {const u=new URL(`https://${host}/w/api.php`);u.search=new URLSearchParams(params).toString();return u;}
function pageDistance(p:Record<string,unknown>,lat:number,lon:number):number{return Math.min(Infinity,...items(p.coordinates).map(v=>{const c=record(v);return distance(lat,lon,c.lat,c.lon);}));}
function pageNames(p:Record<string,unknown>):string[]{return [str(p.title),...items(p.redirects).map(v=>str(record(v).title))].filter(Boolean);}
function matchingPages(raw:unknown,name:string,lat:number,lon:number,diag:MediaDiagnostics):Record<string,unknown>[] {
 const found=new Map<string,Record<string,unknown>>();
 for(const v of items(record(record(raw).query).pages)) {const p=record(v),title=str(p.title); if(p.ns!==0||p.missing||p.invalid||'disambiguation' in record(p.pageprops)||!title||title.length>512||/[|\u0000-\u001f]/.test(title))continue;diag.count('extra.article_candidates');const d=pageDistance(p,lat,lon);if(d>1000){diag.count('extra.article_distance_rejected');continue;}if(!pageNames(p).some(n=>nameMatches(name,n,d))){diag.count('extra.article_name_rejected');continue;}found.set(title,p);}
 return [...found.values()];
}
function claimValues(e:Record<string,unknown>,p:string):unknown[]{return items(record(e.claims)[p]).map(record).filter(s=>['normal','preferred'].includes(str(s.rank))&&record(s.mainsnak).snaktype==='value').sort((a,b)=>Number(b.rank==='preferred')-Number(a.rank==='preferred')).map(s=>record(record(s.mainsnak).datavalue).value);}
function entityNames(e:Record<string,unknown>):string[]{return ['tr','en'].flatMap(l=>[str(record(record(e.labels)[l]).value),...items(record(e.aliases)[l]).map(a=>str(record(a).value))]).filter(Boolean);}
function entityDistance(e:Record<string,unknown>,lat:number,lon:number):number{return Math.min(Infinity,...claimValues(e,'P625').map(v=>{const c=record(v);return /^https?:\/\/www\.wikidata\.org\/entity\/Q2$/.test(str(c.globe))?distance(lat,lon,c.latitude,c.longitude):Infinity;}));}
export function findExtraEntity(raw:unknown,name:string,lat:number,lon:number,diag:MediaDiagnostics):Record<string,unknown>|null {
 const candidates=Object.entries(record(record(raw).entities)).map(([id,v])=>({id,e:record(v)})).filter(({id,e})=>/^Q[1-9]\d*$/.test(id)&&e.id===id&&!('missing' in e)); const found:Record<string,unknown>[]=[];
 for(const {e} of candidates){diag.count('extra.entity_candidates');const d=entityDistance(e,lat,lon);if(d>1000){diag.count('extra.entity_distance_rejected');continue;}if(!entityNames(e).some(n=>nameMatches(name,n,d))){diag.count('extra.entity_name_rejected');continue;}found.push(e);}
 if(found.length!==1){if(found.length>1)diag.count('extra.entity_ambiguous');return null;}return found[0];
}
function metadataValue(meta:Record<string,unknown>,key:string):string{return str(record(meta[key]).value);}
function canonicalLicense(label:string,url:string):{label:string,url:string,pd:boolean}|null {
 const cc=/^CC[ -]+(BY(?:[ -]+SA)?)[ -]+(1\.0|2\.0|2\.5|3\.0|4\.0)$/i.exec(label.trim());
 if(cc){const code=cc[1].toLowerCase().replace(/ +/g,'-');const canonical=`https://creativecommons.org/licenses/${code}/${cc[2]}/`;if(url&&url.replace(/^http:/,'https:').replace(/\/$/,'')!==canonical.slice(0,-1))return null;return {label:`CC ${code.toUpperCase()} ${cc[2]}`,url:canonical,pd:false};}
 if(/^CC0(?: 1\.0)?$/i.test(label)){const canonical='https://creativecommons.org/publicdomain/zero/1.0/';if(url&&url.replace(/^http:/,'https:').replace(/\/$/,'')!==canonical.slice(0,-1))return null;return {label:'CC0 1.0',url:canonical,pd:true};}
 if(/^(?:public domain|public domain mark|pd|pdm)$/i.test(label)&&(!url||/^https?:\/\/creativecommons\.org\/publicdomain\/mark\/1\.0\/?$/.test(url)))return {label:'Public Domain',url:'https://creativecommons.org/publicdomain/mark/1.0/',pd:true};
 return null;
}
export function parseExtraPhoto(page:Record<string,unknown>,diag:MediaDiagnostics):WikimediaPhoto|null {
 const raw={query:{pages:[page]}};const strict=parseWikimediaResponse(raw);if(strict){diag.count('extra.photo_accepted');return strict;}
 const info=record(items(page.imageinfo)[0]),meta=record(info.extmetadata);diag.count('extra.photo_candidates');
 if(metadataValue(meta,'Restrictions')){diag.count('extra.photo_restrictions');return null;}
 const label=metadataValue(meta,'LicenseShortName'),url=metadataValue(meta,'LicenseUrl'),license=canonicalLicense(label,url);
 if(!license){diag.count('extra.photo_license_unknown_or_unsupported');return null;}
 const artist=metadataValue(meta,'Artist')||metadataValue(meta,'Attribution');
 if(!artist&&!license.pd){diag.count('extra.photo_author_missing');return null;}
 const title=str(page.title),photoUrl=str(info.thumburl),photoSourceUrl=str(info.descriptionurl),mime=str(info.mime);
 const trusted=(s:string,hosts:string[])=>{try{const u=new URL(s);return u.protocol==='https:'&&hosts.includes(u.hostname)&&!u.username&&!u.password&&!u.port;}catch{return false;}};
 if(page.missing||page.invalid||!title||!['image/jpeg','image/png','image/webp'].includes(mime)||!trusted(photoUrl,['upload.wikimedia.org','thumb.wikimedia.org'])||!trusted(photoSourceUrl,['commons.wikimedia.org'])){diag.count('extra.photo_bad_url_or_format');return null;}
 const photoAuthor=artist.replace(/<[^>]*>/g,'').replace(/\s+/g,' ').trim()||(license.pd?'Unknown author':'');if(!photoAuthor)return null;
 diag.count('extra.photo_license_recovered');return {title,photoUrl,photoSourceUrl,photoAuthor,photoLicense:license.label,photoLicenseUrl:license.url};
}
export function photoNameMatches(name:string,title:string,d:number,related=false):boolean {
 if(!usable(name)||tokens(title).some(w=>negative.has(w)))return false;
 const a=tokens(name).filter(w=>!kinds.has(w)&&!['province','city','turkey','turkiye'].includes(w)),b=tokens(title),ka=kindsOf(name),kb=kindsOf(title);
 if(!a.length||!a.every(w=>b.includes(w)))return false;
 if(ka.some(w=>kb.includes(w)))return true;
 // For a verified category or a very close geotag, a multi-word distinctive name is sufficient.
 return (related||d<=80)&&a.length>=2;
}
const imageProps={prop:'imageinfo|coordinates',iiprop:'url|extmetadata|mime',iiurlwidth:'500',iilimit:'1',iiextmetadatafilter:'Artist|Attribution|LicenseShortName|LicenseUrl|Restrictions',coprimary:'all',format:'json',formatversion:'2'};
const articleProps={prop:'coordinates|redirects|pageprops',coprimary:'primary',rdnamespace:'0',rdlimit:'20',format:'json',formatversion:'2'};
const pages=(raw:unknown)=>items(record(record(raw).query).pages).map(record);
export async function extraPlaceMedia<T extends PlaceMediaInput>(place:T,client:Client,diag:MediaDiagnostics,locationHint?:string):Promise<T>{
 const result:T={...place};const name=str(place.name),lat=place.latitude,lon=place.longitude;
 if((result.photoUrl&&result.description)||!usable(name)||!coordinatesValid(lat,lon))return result;
 const longitude=lon as number;let budget=14;const start=Date.now();const seen=new Map<string,unknown>();const names=new Set([name]);const attemptedArticles=new Set<string>();const handledEntities=new Set<string>();let linkedId='';
 const get=async(u:URL|null):Promise<unknown>=>{if(!u)return null;const key=u.toString();if(seen.has(key))return seen.get(key);if(budget<=0||Date.now()-start>25000){diag.count('extra.budget_exhausted');return null;}budget--;const raw=await diag.getJson(u,client);seen.set(key,raw);return raw;};
 const setPhoto=(p:WikimediaPhoto|null)=>{if(p&&!result.photoUrl){const {title:_,...fields}=p;Object.assign(result,fields);diag.count('extra.photo_found');}};
 async function photo(file:string){if(result.photoUrl||!file||tokens(file).some(w=>negative.has(w))||file.length>512||/[|\u0000-\u001f]/.test(file))return;const p=pages(await get(buildWikimediaUrl(file)))[0];if(p)setPhoto(parseExtraPhoto(p,diag));}
 async function article(ref:string){if(!ref||result.photoUrl&&result.description)return;const language=ref.split(':')[0];if(!['tr','en'].includes(language))return;if(attemptedArticles.has(ref))return;attemptedArticles.add(ref);const url=buildWikipediaUrl(ref);if(url)url.searchParams.set('ppprop','disambiguation|wikibase_item');const raw=await get(url);const a=parseWikipediaResponse(raw,language);if(!a)return;const qid=str(record(pages(raw)[0]?.pageprops).wikibase_item);if(/^Q[1-9]\d*$/.test(qid)&&!result.wikidata)linkedId=qid;names.add(a.title);if(!result.description&&a.description){result.description=a.description;result.descriptionLanguage=a.language;result.descriptionSourceUrl=a.sourceUrl;result.descriptionLicense=a.license;result.descriptionLicenseUrl=a.licenseUrl;diag.count('extra.description_found');}if(a.imageFileName)await photo(a.imageFileName);result.wikipedia??=ref;}
 async function category(ref:string){if(result.photoUrl||!ref)return;const u=buildWikimediaCategoryUrl(ref);if(!u)return;u.searchParams.set('gcmlimit','30');for(const p of pages(await get(u))){if(![...names].some(n=>photoNameMatches(n,str(p.title),Infinity,true))){diag.count('extra.category_name_rejected');continue;}setPhoto(parseExtraPhoto(p,diag));if(result.photoUrl)break;}}
 async function entity(e:Record<string,unknown>){const id=str(e.id);if(!/^Q[1-9]\d*$/.test(id)||handledEntities.has(id))return;handledEntities.add(id);result.wikidata??=id;entityNames(e).forEach(n=>names.add(n));const links=record(e.sitelinks);for(const lang of ['tr','en']){const title=str(record(links[`${lang}wiki`]).title);if(title)await article(`${lang}:${title}`);}if(!result.description){for(const lang of ['tr','en']){const text=str(record(record(e.descriptions)[lang]).value);if(text&&text.length<=350){result.description=text;result.descriptionLanguage=lang;result.descriptionSourceUrl=`https://www.wikidata.org/wiki/${id}`;result.descriptionLicense='CC0 1.0';result.descriptionLicenseUrl='https://creativecommons.org/publicdomain/zero/1.0/';diag.count('extra.structured_description_found');break;}}}for(const f of claimValues(e,'P18').map(str).filter(Boolean).slice(0,3)){await photo(f);if(result.photoUrl)break;}for(const c of claimValues(e,'P373').map(str).filter(Boolean).slice(0,1))await category(`Category:${c}`);}
 const entityUrl=(id:string)=>api('www.wikidata.org',{action:'wbgetentities',ids:id,props:'labels|aliases|claims|sitelinks|descriptions',languages:'tr|en',sitefilter:'trwiki|enwiki',format:'json'});
 if(result.wikipedia)await article(result.wikipedia);
 const initialId=result.wikidata||linkedId;if(initialId&&/^Q[1-9]\d*$/.test(initialId)){const e=record(record(record(await get(entityUrl(initialId))).entities)[initialId]);if(e.id===initialId)await entity(e);}
 if(!result.photoUrl&&result.wikimediaCommons){const ref=result.wikimediaCommons;if(/^File:/i.test(ref))await photo(ref);else await category(ref);}
 // Prioritize batched geo photo candidates before long text searches; one request yields metadata for all candidates.
 if(!result.photoUrl){const raw=await get(api('commons.wikimedia.org',{action:'query',generator:'geosearch',ggsnamespace:'6',ggsprimary:'all',ggsradius:'300',ggslimit:'50',ggscoord:`${lat}|${longitude}`,...imageProps}));for(const p of pages(raw).sort((a,b)=>pageDistance(a,lat,longitude)-pageDistance(b,lat,longitude))){const d=pageDistance(p,lat,longitude);if(d>300){diag.count('extra.commons_distance_rejected');continue;}if(![...names].some(n=>photoNameMatches(n,str(p.title),d))){diag.count('extra.commons_name_rejected');continue;}setPhoto(parseExtraPhoto(p,diag));if(result.photoUrl)break;}}
 // Photos without a geotag can still have a strong place and locality title. A geotag, when present, must agree.
 if(!result.photoUrl&&locationHint&&tokens(locationHint).length){const local=tokens(locationHint);for(const q of [...new Set([queryVariants(name,'tr')[0],queryVariants(name,'en')[0]].filter(Boolean))]){const raw=await get(api('commons.wikimedia.org',{action:'query',generator:'search',gsrnamespace:'6',gsrlimit:'20',gsrsearch:`${q} ${locationHint}`,...imageProps}));for(const p of pages(raw)){const d=pageDistance(p,lat,longitude),title=str(p.title);if((Number.isFinite(d)&&d>300)||(!Number.isFinite(d)&&!local.every(w=>tokens(title).includes(w)))||![...names].some(n=>photoNameMatches(n,title,d))){diag.count('extra.commons_text_rejected');continue;}setPhoto(parseExtraPhoto(p,diag));if(result.photoUrl)break;}if(result.photoUrl)break;}}
 if(!result.wikipedia&&!result.wikidata){for(const lang of ['tr','en'] as const){const host=`${lang}.wikipedia.org`;const u=api(host,{action:'query',generator:'geosearch',ggsnamespace:'0',ggsprimary:'primary',ggsradius:'1000',ggslimit:'50',ggscoord:`${lat}|${longitude}`,...articleProps});let matches=matchingPages(await get(u),name,lat,longitude,diag);if(matches.length!==1){for(const q of queryVariants(name,lang)){const search=buildWikipediaNameSearchUrl(q);if(!search)continue;search.hostname=host;search.searchParams.set('gsrlimit','20');matches=matchingPages(await get(search),name,lat,longitude,diag);if(matches.length===1)break;}}if(matches.length===1){const p=matches[0];await article(`${lang}:${str(p.title)}`);const id=str(record(p.pageprops).wikibase_item)||linkedId;if(/^Q[1-9]\d*$/.test(id)){const e=record(record(record(await get(entityUrl(id))).entities)[id]);if(e.id===id)await entity(e);}break;}}}
 if((!result.photoUrl||!result.description)&&!result.wikidata){for(const lang of ['tr','en'] as const){for(const q of queryVariants(name,lang)){const search=buildWikidataNameSearchUrl(q);if(!search)continue;search.searchParams.set('language',lang);search.searchParams.set('uselang',lang);const u=buildWikidataCandidatesUrl(await get(search));if(u)u.searchParams.set('props','labels|aliases|claims|sitelinks|descriptions');const e=findExtraEntity(await get(u),name,lat,longitude,diag);if(!e)continue;const links=record(e.sitelinks);const refs=['tr','en'].map(l=>`${l}:${str(record(links[`${l}wiki`]).title)}`);if(result.wikipedia&&!refs.includes(result.wikipedia)){diag.count('extra.entity_conflicting_article');continue;}await entity(e);break;}if(result.wikidata)break;}}
 return result;
}
