(()=> {
  const input=document.getElementById('referenceQuickSearch');
  const go=document.getElementById('referenceSearchGo');
  const listingsRoot=document.getElementById('referenceUsedListings');
  const balanceNode=document.getElementById('referenceBalanceValue');
  const totalNode=document.getElementById('referenceOrderTotal');
  const doneNode=document.getElementById('referenceOrderDone');
  const activeNode=document.getElementById('referenceOrderActive');
  const escapeHtml=value=>String(value??'').replace(/[&<>"']/g,char=>({'&':'&amp;','<':'&lt;','>':'&gt;','"':'&quot;',"'":'&#39;'}[char]));
  const runSearch=()=>{
    const target=document.getElementById('serviceSearch');
    if(target){target.value=input?.value||'';target.dispatchEvent(new Event('input',{bubbles:true}));}
    document.getElementById('store')?.scrollIntoView({behavior:'smooth',block:'start'});
  };
  if(go)go.addEventListener('click',runSearch);
  if(input)input.addEventListener('keydown',event=>{if(event.key==='Enter'){event.preventDefault();runSearch();}});
  const client=window.supabase?.createClient?.(
    'https://jdvhiavdpscimbndmygd.supabase.co',
    'sb_publishable_SL2GK8lz9nqfKxACPE8VoQ_8kGK2oL6',
    {auth:{persistSession:true,autoRefreshToken:true,storageKey:'sb-jdvhiavdpscimbndmygd-auth-token'}}
  );
  const conditionLabels={new:'جديد',like_new:'كسر زيرو',excellent:'ممتاز',good:'جيد جدًا',fair:'مقبول',for_parts:'قطع غيار'};
  async function loadPublishedListings(){
    if(!listingsRoot||!client)return;
    try{
      const {data,error}=await client.from('used_phone_listings')
        .select('id,title,brand,model,condition,price,currency,city,governorate,used_phone_listing_images(storage_path,sort_order)')
        .eq('status','published').order('published_at',{ascending:false}).limit(6);
      if(error)throw error;
      const items=(data||[]).map(item=>{
        const images=(item.used_phone_listing_images||[]).slice().sort((a,b)=>(a.sort_order||0)-(b.sort_order||0));
        const path=images[0]?.storage_path;
        const image=path?client.storage.from('used-phone-photos').getPublicUrl(path).data.publicUrl:'';
        return {...item,image};
      });
      listingsRoot.innerHTML=items.length?items.map(item=>`
        <a class="referenceUsedCard" href="/used-phones.html" aria-label="عرض إعلان ${escapeHtml(item.title)}">
          <span class="referenceUsedVisual referencePhonePhoto">${item.image?'<img src="'+escapeHtml(item.image)+'" alt="'+escapeHtml(item.title)+'" loading="lazy">':'<span class="referenceUsedNoPhoto">📱</span>'}</span>
          <b>${escapeHtml(item.brand)} ${escapeHtml(item.model)}</b>
          <small>${escapeHtml(conditionLabels[item.condition]||item.condition||'')}</small>
          <strong>${Number(item.price||0).toLocaleString('ar-EG')} ${escapeHtml(item.currency||'EGP')}</strong>
        </a>`).join(''):'<div class="referenceUsedEmpty">لا توجد إعلانات منشورة حاليًا. يمكنك إضافة إعلانك من سوق المستعمل.</div>';
    }catch(error){
      listingsRoot.innerHTML='<div class="referenceUsedEmpty">تعذر تحميل الإعلانات الآن. افتح سوق المستعمل لعرض الإعلانات المتاحة.</div>';
      console.warn('KRYVON homepage marketplace preview:',error);
    }
  }
  async function loadAccountSummary(){
    if(!client)return;
    try{
      const {data:{user},error:authError}=await client.auth.getUser();
      if(authError||!user){
        if(balanceNode)balanceNode.textContent='سجّل الدخول لعرض رصيدك';
        return;
      }
      if(balanceNode)balanceNode.textContent='جارٍ تحميل الرصيد…';
      const [walletResult,ordersResult]=await Promise.all([
        client.from('wallet_accounts').select('*').eq('user_id',user.id),
        client.from('orders').select('status').eq('user_id',user.id)
      ]);
      if(walletResult.error)throw walletResult.error;
      const wallets=walletResult.data||[];
      const egp=wallets.find(row=>String(row.currency||'').toUpperCase()==='EGP')||wallets[0];
      const amount=egp?(egp.balance??egp.available_balance??egp.amount):null;
      if(balanceNode)balanceNode.textContent=amount===null?'—':Number(amount).toLocaleString('en-US',{minimumFractionDigits:2,maximumFractionDigits:2})+' '+(egp.currency||'EGP');
      if(ordersResult.error)throw ordersResult.error;
      const orders=ordersResult.data||[];
      if(totalNode)totalNode.textContent=String(orders.length);
      if(doneNode)doneNode.textContent=String(orders.filter(order=>order.status==='completed').length);
      if(activeNode)activeNode.textContent=String(orders.filter(order=>['pending','confirmed','processing'].includes(order.status)).length);
    }catch(error){
      if(balanceNode)balanceNode.textContent='عرض التفاصيل من حسابك';
      console.info('KRYVON account summary is not available for this session:',error);
    }
  }
  loadPublishedListings();
  loadAccountSummary();
  client?.auth?.onAuthStateChange?.(()=>loadAccountSummary());
})();