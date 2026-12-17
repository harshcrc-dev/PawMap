import React, {useEffect, useState} from 'react';

const roleOptions=[
  {value:'event_host',label:'Host an event',intro:'Request organizer access for a verified organization.'},
  {value:'foster',label:'Become a foster caregiver',intro:'Tell us about your home, availability, and animal-care experience.'},
  {value:'adopter',label:'Become an adopter',intro:'Share your household setup and plan for long-term animal care.'},
  {value:'seller',label:'Offer pet products or services',intro:'Seller applications are for pet supplies and services, not live animal sales.'}
];

const detailFields={
  event_host:[
    ['organization_id','Verified organization','organization',true],
    ['event_kind','Event or camp type',['Competition','Health camp','Adoption / foster day','Workshop','Community meetup','Feeding drive','Other'],true],
    ['proposed_date','Proposed event date','date',true],
    ['event_plan','What are you planning?','textarea',true],
    ['venue','Proposed venue','text',true],
    ['capacity','Expected attendance','text',true],
    ['safety_plan','Animal and attendee safety plan','textarea',true]
  ],
  foster:[
    ['housing_type','Housing situation',['Owned','Rented','Family home','Other'],true],
    ['household_consent','Have all household members agreed?',['Yes','No'],true],
    ['landlord_permission','Landlord / housing permission',['Not applicable','Confirmed','Not yet confirmed'],true],
    ['other_pets','Other animals in the home','textarea',true],
    ['availability','Availability and expected foster duration','textarea',true],
    ['emergency_plan','Plan for urgent veterinary care and transport','textarea',true]
  ],
  adopter:[
    ['living_arrangement','Living arrangement',['Owned home','Rented home','Family home','Other'],true],
    ['household_consent','Have all household members agreed?',['Yes','No'],true],
    ['other_pets','Other animals in the home','textarea',true],
    ['care_plan','Daily care, time, and long-term plan','textarea',true],
    ['vet_plan','Veterinary care plan and preferred clinic','textarea',true]
  ],
  seller:[
    ['business_name','Business or shop name','text',true],
    ['categories','Products or services offered','textarea',true],
    ['licenses','Business registration or applicable licences','textarea',true],
    ['return_policy','Product safety, returns, and customer-support policy','textarea',true],
    ['website','Business website or public page','url',false],
    ['no_live_animals','Confirm no live animals are offered for sale',[{value:'yes',label:'Yes, products and services only'}],true]
  ]
};

const emptyContact={full_name:'',email:'',phone:'',home_address:'',area:'',postal_code:'',experience:''};

function ApplicationField({label,required,children,help}){
  return <label className="field"><span>{label}{required?' *':''}</span>{children}{help&&<small className="field-help">{help}</small>}</label>
}

function ApplicationFormField({field,value,onChange,organizations,disabled}){
  const [key,label,kind,required]=field;
  const common={name:key,required,disabled,value:value??'',onChange:event=>onChange(key,event.target.value)};
  return <ApplicationField label={label} required={required}>
    {Array.isArray(kind)?<select {...common}><option value="">Choose an option</option>{kind.map(option=>typeof option==='string'?<option key={option} value={option}>{option}</option>:<option key={option.value} value={option.value}>{option.label}</option>)}</select>
      :kind==='organization'?<select {...common}><option value="">Select a verified organization</option>{organizations.map(org=><option key={org.id} value={org.id}>{org.name} · {org.area}</option>)}</select>
      :kind==='textarea'?<textarea {...common} rows="3" maxLength={2000}/>
      :<input {...common} type={kind} maxLength={kind==='url'?240:undefined}/>}
  </ApplicationField>
}

export function ResponsibleRoleApplications({session,api,onSignIn,initialRole='foster'}){
  const [role,setRole]=useState(initialRole);
  const [contact,setContact]=useState(emptyContact);
  const [details,setDetails]=useState({});
  const [applications,setApplications]=useState([]);
  const [organizations,setOrganizations]=useState([]);
  const [loading,setLoading]=useState(false);
  const [busy,setBusy]=useState(false);
  const [consent,setConsent]=useState(false);
  const [error,setError]=useState('');
  const [notice,setNotice]=useState('');

  useEffect(()=>{
    setRole(initialRole);
    setDetails({});
    setConsent(false);
    setError('');
    setNotice('');
  },[initialRole]);

  async function loadApplications(){
    if(!session){setApplications([]);return}
    setLoading(true);
    setError('');
    try{
      setApplications(await api('/rest/v1/rpc/role_application_my_list',{method:'POST',token:session.access_token,body:{}}));
    }catch(err){setError(err.message)}finally{setLoading(false)}
  }

  useEffect(()=>{loadApplications()},[session?.access_token]);
  useEffect(()=>{
    let active=true;
    if(role!=='event_host'||!session){setOrganizations([]);return()=>{active=false}}
    api('/rest/v1/rpc/organization_directory',{method:'POST',token:session.access_token,body:{}})
      .then(rows=>{if(active)setOrganizations(rows)})
      .catch(err=>{if(active)setError(err.message)});
    return()=>{active=false}
  },[role,session?.access_token]);

  async function submit(event){
    event.preventDefault();
    if(!session){onSignIn();return}
    setBusy(true);
    setError('');
    setNotice('');
    try{
      await api('/rest/v1/rpc/role_application_submit',{
        method:'POST',
        token:session.access_token,
        body:{
          p_role:role,
          p_full_name:contact.full_name.trim(),
          p_email:contact.email.trim(),
          p_phone:contact.phone.trim(),
          p_home_address:contact.home_address.trim(),
          p_area:contact.area.trim(),
          p_postal_code:contact.postal_code.trim(),
          p_experience:contact.experience.trim(),
          p_details:details,
          p_privacy_consent:consent
        }
      });
      setNotice('Application submitted privately for review.');
      setDetails({});
      setConsent(false);
      await loadApplications();
    }catch(err){setError(err.message)}finally{setBusy(false)}
  }

  const selected=roleOptions.find(option=>option.value===role);
  const alreadyApproved=applications.some(application=>application.role===role&&application.status==='approved');
  return <section className="community-panel responsible-applications">
    <div className="section-kicker">RESPONSIBLE COMMUNITY ROLES</div>
    <h2>Apply to take part</h2>
    <p>Applications are reviewed before decisions are made. Event-host approval adds organizer access to the selected verified organization. Foster/adopter approvals are eligibility records, not a match; seller approval does not create a store or process transactions. Your phone number and full address are private to you and authorized PawMap reviewers.</p>
    {!session?<div className="community-empty"><p>Sign in or create an account to apply.</p><button className="primary" type="button" onClick={onSignIn}>Sign up / log in</button></div>:<>
      <form className="role-application-form" onSubmit={submit}>
        <ApplicationField label="I want to" required>
          <select value={role} onChange={event=>{setRole(event.target.value);setDetails({});setConsent(false);setError('');setNotice('')}}>
            {roleOptions.map(option=><option key={option.value} value={option.value}>{option.label}</option>)}
          </select>
        </ApplicationField>
        <p className="role-intro">{selected.intro}</p>
        {role==='event_host'&&!organizations.length&&<div className="community-empty">No verified organizations are available yet. First <a href="#organization-apply">apply as an organization</a>; event hosting requires an approved organization.</div>}
        <div className="form-grid">
          <ApplicationField label="Full legal name" required><input required maxLength="120" autoComplete="name" value={contact.full_name} onChange={event=>setContact({...contact,full_name:event.target.value})}/></ApplicationField>
          <ApplicationField label="Email address" required><input required type="email" maxLength="254" autoComplete="email" value={contact.email} onChange={event=>setContact({...contact,email:event.target.value})}/></ApplicationField>
          <ApplicationField label="Phone number" required help="Include country code if outside India."><input required type="tel" pattern="\+?[0-9][0-9 ()-]{6,19}" maxLength="24" autoComplete="tel" value={contact.phone} onChange={event=>setContact({...contact,phone:event.target.value})}/></ApplicationField>
          <ApplicationField label="Locality / service area" required><input required maxLength="160" value={contact.area} onChange={event=>setContact({...contact,area:event.target.value})}/></ApplicationField>
          <ApplicationField label="Full residential or business address" required help="Private application data; never shown in public posts."><textarea required rows="3" maxLength="500" autoComplete="street-address" value={contact.home_address} onChange={event=>setContact({...contact,home_address:event.target.value})}/></ApplicationField>
          <ApplicationField label="PIN code" required><input required inputMode="numeric" pattern="[0-9]{6}" maxLength="6" autoComplete="postal-code" value={contact.postal_code} onChange={event=>setContact({...contact,postal_code:event.target.value})}/></ApplicationField>
        </div>
        <ApplicationField label="Relevant experience" required help="Share practical experience and training; do not include another person's private contact details.">
          <textarea required rows="3" maxLength="1500" value={contact.experience} onChange={event=>setContact({...contact,experience:event.target.value})}/>
        </ApplicationField>
        <div className="form-grid role-detail-grid">
          {detailFields[role].map(field=><ApplicationFormField key={field[0]} field={field} value={details[field[0]]} organizations={organizations} disabled={busy} onChange={(key,value)=>setDetails(current=>({...current,[key]:value}))}/>)}
        </div>
        {role==='seller'&&<div className="notice">PawMap does not process payments or sales. Do not list live animals, medicines requiring prescriptions, or products that violate applicable laws.</div>}
        {alreadyApproved&&<div className="community-success" role="status">This role is already approved for your account.</div>}
        <label className="check-row"><input required type="checkbox" checked={consent} onChange={event=>setConsent(event.target.checked)}/> I confirm this information is accurate and consent to its private use for application review and safety checks.</label>
        {error&&<div className="form-error" role="alert">{error}</div>}
        {notice&&<div className="community-success" role="status">{notice}</div>}
        <button className="primary wide" disabled={busy||alreadyApproved}>{busy?'Submitting…':alreadyApproved?'Already approved':'Submit private application'}</button>
      </form>
      <div className="role-application-status">
        <h3>Your applications</h3>
        {loading?<p>Loading applications…</p>:applications.length?applications.map(application=><article className="role-status-card" key={application.id}>
          <div><strong>{roleOptions.find(option=>option.value===application.role)?.label||application.role}</strong><span className={'verification-badge '+application.status}>{application.status}</span></div>
          <small>Submitted {new Date(application.created_at).toLocaleDateString('en-IN')}</small>
          {application.reviewer_notes&&<p>{application.reviewer_notes}</p>}
        </article>):<div className="community-empty">No role applications yet.</div>}
      </div>
    </>}
  </section>
}

export function RoleApplicationsAdmin({session,api}){
  const [applications,setApplications]=useState([]);
  const [notes,setNotes]=useState({});
  const [busy,setBusy]=useState('');
  const [loading,setLoading]=useState(true);
  const [error,setError]=useState('');

  async function load(){
    setLoading(true);
    setError('');
    try{
      setApplications(await api('/rest/v1/rpc/admin_role_application_list',{method:'POST',token:session.access_token,body:{}}));
    }catch(err){setError(err.message)}finally{setLoading(false)}
  }
  useEffect(()=>{load()},[session?.access_token]);

  async function review(application,status){
    setBusy(application.id);
    setError('');
    try{
      await api('/rest/v1/rpc/admin_role_application_review',{
        method:'POST',
        token:session.access_token,
        body:{p_application_id:application.id,p_status:status,p_notes:notes[application.id]||''}
      });
      await load();
    }catch(err){setError(err.message)}finally{setBusy('')}
  }

  return <section className="admin-section role-review-section">
    <h2>Responsible role applications <span>{applications.length}</span></h2>
    <p>These records contain private contact and address information. Use it only to review the application.</p>
    {error&&<div className="admin-error" role="alert">{error}</div>}
    {loading?<p>Loading applications…</p>:applications.length?applications.map(application=><article className="role-review-card" key={application.id}>
      <div className="role-review-heading">
        <div><span className={'verification-badge '+application.status}>{application.status}</span><span className="eyebrow">{application.role.replace('_',' ')} · u/{application.username} · {new Date(application.created_at).toLocaleDateString('en-IN')}</span><h3>{application.full_name}</h3></div>
        {application.status==='pending'&&<div className="admin-actions"><button className="primary" disabled={!!busy} onClick={()=>review(application,'approved')}>{busy===application.id?'Saving…':'Approve'}</button><button className="outline" disabled={!!busy} onClick={()=>review(application,'rejected')}>Reject</button></div>}
      </div>
      <div className="role-review-contact"><span>{application.email}</span><span>{application.phone}</span><span>{application.home_address}, {application.area}, {application.postal_code}</span></div>
      <p><strong>Experience:</strong> {application.experience}</p>
      <dl>{Object.entries(application.details||{}).map(([key,value])=><div key={key}><dt>{key.replace(/_/g,' ')}</dt><dd>{String(value)}</dd></div>)}</dl>
      <ApplicationField label="Private reviewer notes">
        <textarea rows="2" maxLength="1000" value={notes[application.id]??application.reviewer_notes??''} onChange={event=>setNotes(current=>({...current,[application.id]:event.target.value}))}/>
      </ApplicationField>
      {application.status!=='pending'&&<button className="outline" disabled={!!busy} onClick={()=>review(application,application.status)}>Save reviewer notes</button>}
    </article>):<div className="community-empty">No role applications yet.</div>}
  </section>
}
