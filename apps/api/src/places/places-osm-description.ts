export interface OsmDescription { description:string; descriptionLanguage:string|null; descriptionSourceUrl:string; descriptionLicense:string; descriptionLicenseUrl:string; }
const record=(v:unknown):Record<string,unknown>=>v&&typeof v==='object'&&!Array.isArray(v)?v as Record<string,unknown>:{};
const text=(v:unknown)=>typeof v==='string'?v.trim():'';
/** Only reuse actual provider-supplied POI descriptions. No generated history, no extra HTTP requests. */
export function osmDescription(feature:unknown):OsmDescription|null {
 const p=record(record(feature).properties),source=record(p.datasource),raw=record(source.raw);
 if(!/^openstreetmap$/i.test(text(source.sourcename)))return null;
 const license=text(source.license);if(!/^(?:open database license|odbl)(?:\s+1\.0)?$/i.test(license))return null;
 let description='',language:'tr'|'en'|null=null;
 for(const [key,lang] of [['description:tr','tr'],['description',null],['description:en','en']] as const){const candidate=text(raw[key]);if(candidate.length>=20&&candidate.length<=1000&&!/[<>\u0000-\u001f]/.test(candidate)&&!/^https?:/i.test(candidate)){description=candidate;language=lang;break;}}
 if(!description)return null;
 const osmType=({n:'node',w:'way',r:'relation',node:'node',way:'way',relation:'relation'} as Record<string,string>)[String(raw.osm_type??'')];const id=String(raw.osm_id??'');
 const descriptionSourceUrl=osmType&&/^\d+$/.test(id)?`https://www.openstreetmap.org/${osmType}/${id}`:'https://www.openstreetmap.org/copyright';
 return {description,descriptionLanguage:language,descriptionSourceUrl,descriptionLicense:'Open Database License (OpenStreetMap contributors)',descriptionLicenseUrl:'https://opendatacommons.org/licenses/odbl/1-0/'};
}

export function geoapifyMediaLocation(feature:unknown):string|null {
 const p=record(record(feature).properties);
 for(const key of ['state','city']){const v=text(p[key]);if(v.length>=3&&v.length<=100&&/^[\p{L} .'-]+$/u.test(v))return v;}return null;
}
