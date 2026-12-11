import type { PlaceMediaInput } from './places.types.js';
import type { MediaDiagnostics } from './places-media-diagnostics.js';
import { tokens, queryVariants, record, items, str, photoNameMatches } from './places-media-extra.js';
import type { WikimediaPhoto } from './places-wikimedia.js';

function trustedFlickr(s:string,image:boolean):boolean {try{const u=new URL(s);return u.protocol==='https:'&&!u.username&&!u.password&&!u.port&&(image? (u.hostname==='live.staticflickr.com'||/^farm\d+\.staticflickr\.com$/.test(u.hostname))&&/\.(?:jpg|jpeg|png|webp)$/i.test(u.pathname) : ['www.flickr.com','flickr.com'].includes(u.hostname)&&/^\/photos\/[^/]+\/\d+\/?$/.test(u.pathname));}catch{return false;}}
export function parseIndependentPhoto(raw:unknown,name:string,diag:MediaDiagnostics,locationHint?:string):WikimediaPhoto|null {
 const hits=record(raw).results;if(!Array.isArray(hits)){diag.count('openverse.invalid_response');return null;}if(!hits.length)diag.count('openverse.no_results');
 const accepted:WikimediaPhoto[]=[];
 for(const v of hits.slice(0,20)){const p=record(v);diag.count('openverse.candidates');const title=str(p.title),tags=items(p.tags).map(v=>str(record(v).name)).join(' ');
  if(p.source!=='flickr'||p.provider!=='flickr'||p.mature!==false||p.category!=='photograph'){diag.count('openverse.not_flickr_photo');continue;}
  // No coordinate field in Openverse. Require a strong multi-token title; never accept a tag-only or generic photo.
  const kinds=new Set(['museum','madrasa','castle','mosque','monument','palace','pavilion','house','center','memorial','hall','history','education','province','city','archaeology','exhibition','war','bicycle','tomb']);
  const names=tokens(name).filter(t=>!kinds.has(t));
  const locality=locationHint?tokens(locationHint):[];const localityMatches=locality.length>0&&locality.every(w=>tokens(`${title} ${tags}`).includes(w));
  if((locality.length ? !localityMatches : names.length<2)||!names.every(t=>tokens(title).includes(t))||!photoNameMatches(name,title,Infinity)||!photoNameMatches(name,`${title} ${tags}`,Infinity)){diag.count('openverse.name_or_location_unverified');continue;}
  const photoUrl=str(p.url),photoSourceUrl=str(p.foreign_landing_url);if(!trustedFlickr(photoUrl,true)||!trustedFlickr(photoSourceUrl,false)){diag.count('openverse.invalid_url');continue;}
  const code=str(p.license),version=str(p.license_version),provided=str(p.license_url).replace(/^http:/,'https:').replace(/\/$/,'');
  const canonical=code==='cc0'?'https://creativecommons.org/publicdomain/zero/1.0/':code==='pdm'?'https://creativecommons.org/publicdomain/mark/1.0/':['by','by-sa'].includes(code)&&['1.0','2.0','2.5','3.0','4.0'].includes(version)?`https://creativecommons.org/licenses/${code}/${version}/`:'';
  if(!canonical||provided&&provided!==canonical.slice(0,-1)){diag.count('openverse.license_unknown_or_conflict');continue;}
  const author=str(p.creator);if(!author&&!['cc0','pdm'].includes(code)){diag.count('openverse.author_missing');continue;}
  accepted.push({title,photoUrl,photoSourceUrl,photoAuthor:author||'Unknown author',photoLicense:code==='pdm'?'Public Domain':code==='cc0'?'CC0 1.0':`CC ${code.toUpperCase()} ${version}`,photoLicenseUrl:canonical});
 }
 if(accepted.length){diag.count('openverse.photo_found');return accepted[0];}return null;
}
export class IndependentPhotoProvider {
 private pending=0;private next=0;private blocked=0;private queue:Promise<void>=Promise.resolve();private cache=new Map<string,{data:unknown,expires:number}>();
 constructor(private readonly request:typeof fetch=fetch){}
 private async get(q:string,diag:MediaDiagnostics):Promise<unknown>{const u=new URL('https://api.openverse.org/v1/images/');u.search=new URLSearchParams({q,source:'flickr',license:'by,by-sa,cc0,pdm',category:'photograph',mature:'false',page_size:'20'}).toString();const key=u.toString();const cached=this.cache.get(key);if(cached&&cached.expires>Date.now()){diag.count('openverse.cache_hit');return cached.data;}if(this.pending>=3||Date.now()<this.blocked){diag.count('openverse.queue_or_backoff');return null;}this.pending++;const task=this.queue.then(async()=>{if(Date.now()<this.blocked)return null;await new Promise<void>(r=>setTimeout(r,Math.max(0,this.next-Date.now())));this.next=Date.now()+3100;diag.count('openverse.lookups');try{const response=await this.request(u,{headers:{Accept:'application/json'},redirect:'error',signal:AbortSignal.timeout(7000)});if(!response.ok){diag.count(`openverse.http_${response.status}`);if([429,503].includes(response.status)){const v=response.headers.get('Retry-After');const ms=v&&/^\d+$/.test(v)?Number(v)*1000:v?Date.parse(v)-Date.now():60000;this.blocked=Date.now()+Math.max(60000,Number.isFinite(ms)?ms:60000);}await response.body?.cancel();return null;}const data:unknown=await response.json();if(this.cache.size>=200){const first=this.cache.keys().next().value;if(first!==undefined)this.cache.delete(first);}this.cache.set(key,{data,expires:Date.now()+3600000});diag.count('openverse.success');return data;}catch(e){diag.count(e instanceof Error&&['AbortError','TimeoutError'].includes(e.name)?'openverse.timeout':'openverse.request_error');return null;}});this.queue=task.then(()=>undefined,()=>undefined);try{return await task;}finally{this.pending--;}}
 async enrich<T extends PlaceMediaInput>(place:T,diag:MediaDiagnostics,locationHint?:string):Promise<T>{if(place.photoUrl||!place.name)return place;const words=tokens(place.name);if(words.length<3&&!locationHint){diag.count('openverse.name_not_distinctive');return place;}const queries=[...new Set([queryVariants(place.name,'tr')[0],queryVariants(place.name,'en')[0]].filter((q):q is string=>!!q))].slice(0,3);for(const q of queries){const p=parseIndependentPhoto(await this.get(locationHint?`${q} ${locationHint}`:q,diag),place.name,diag,locationHint);if(p){const {title:_,...fields}=p;return {...place,...fields};}if(Date.now()<this.blocked)break;}return place;}
}
