// ẨN MỤC MENU THEO QUYỀN NGAY KHI MENU VỪA ĐƯỢC TẢI (trước khi trình duyệt vẽ),
// tránh hiện tượng mục bị ẩn lại hiện ra thoáng qua mỗi lần chuyển trang.
(function(){
  var acl={'tong-quan.html':['ADMIN','LETAN','BACSI','DUOCSI'],'hoc-vien.html':['ADMIN','LETAN'],'ho-so-benh-nhan.html':['ADMIN','LETAN','BACSI'],'lich-hen.html':['ADMIN','LETAN','BACSI'],'kham-benh.html':['BACSI'],'nha-thuoc.html':['ADMIN','DUOCSI'],'thu-phi.html':['ADMIN','LETAN'],'tai-khoan.html':['ADMIN'],'lich-su.html':['ADMIN'],'bao-cao.html':['ADMIN'],'nhan-su.html':['ADMIN'],'cham-soc.html':['ADMIN','LETAN'],'phan-hoi.html':['ADMIN','LETAN']};
  window.YUNA_ACL=acl;
  var user=null;try{user=JSON.parse(localStorage.getItem('yunaCurrentUser')||'null')}catch(e){}
  var role=(user&&user.role)||'BENHNHAN';
  var page=location.pathname.split('/').pop();
  var side=document.querySelector('.admin-sidebar');
  if(!side)return;
  var shown=0;
  side.querySelectorAll('a[href]').forEach(function(a){
    var t=(a.getAttribute('href')||'').split('/').pop();
    if(!acl[t])return;
    var ok=acl[t].indexOf(role)>-1;
    a.hidden=!ok;
    if(ok)shown++;
    a.classList.toggle('active',t===page);
  });
  var cap=side.querySelector('.side-caption');
  if(cap)cap.hidden=!shown;

  // CÁC TRANG ĐƯỢC modules.js VẼ LẠI NỘI DUNG: ẨN KHUNG NỘI DUNG MẪU CHO TỚI KHI VẼ XONG,
  // để không bị nháy bảng dữ liệu giả (demo) trước khi dữ liệu thật hiện ra.
  var dynamic=['lich-hen.html','ho-so-benh-nhan.html','kham-benh.html','nha-thuoc.html','thu-phi.html','tai-khoan.html','lich-su.html','bao-cao.html','hoc-vien.html','nhan-su.html','cham-soc.html','phan-hoi.html'];
  if(dynamic.indexOf(page)>-1){
    var st=document.createElement('style');
    st.textContent='.yc-loading .admin-panel{visibility:hidden}';
    document.head.appendChild(st);
    var root=document.documentElement;
    root.classList.add('yc-loading');
    var reveal=function(){root.classList.remove('yc-loading')};
    // Phòng hờ: nếu có lỗi JS thì vẫn hiện trang, không để trắng.
    window.addEventListener('load',reveal);
    setTimeout(reveal,2500);
  }
})();
