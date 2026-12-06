// KIỂM TRA PHIÊN ĐĂNG NHẬP VÀ QUYỀN TRUY CẬP ADMIN
const adminSession=JSON.parse(localStorage.getItem('yunaCurrentUser')||'null');
if(!adminSession){
    window.location.href='../../nguoi_dung/html/dang-nhap.html';
}else if(!['ADMIN','LETAN','BACSI','DUOCSI'].includes(adminSession.role)){
    // CHẶN BỆNH NHÂN TRUY CẬP KHU VỰC NỘI BỘ
    window.location.href='../../nguoi_dung/html/trang-chu.html';
}

// MENU ĐIỀU HƯỚNG DÀNH CHO MÀN HÌNH NHỎ
const mobileMenu=document.getElementById('mobileMenu');
const adminSidebar=document.querySelector('.admin-sidebar');
let adminOverlay=document.querySelector('.admin-overlay');
if(adminSidebar && !adminOverlay){
    adminOverlay=document.createElement('div');
    adminOverlay.className='admin-overlay';
    adminOverlay.setAttribute('aria-hidden','true');
    document.body.appendChild(adminOverlay);
}
function closeAdminMenu(){
    if(adminSidebar) adminSidebar.classList.remove('open');
    if(adminOverlay) adminOverlay.classList.remove('show');
    if(mobileMenu) mobileMenu.setAttribute('aria-expanded','false');
    if(mobileMenu) mobileMenu.setAttribute('aria-label','Mở menu điều hướng');
}
function openAdminMenu(){
    if(!adminSidebar) return;
    adminSidebar.classList.add('open');
    if(adminOverlay) adminOverlay.classList.add('show');
    if(mobileMenu){mobileMenu.setAttribute('aria-expanded','true');mobileMenu.setAttribute('aria-label','Đóng menu điều hướng');}
}
if(mobileMenu && adminSidebar){
    mobileMenu.setAttribute('aria-label','Mở menu điều hướng');
    mobileMenu.setAttribute('aria-expanded','false');
    mobileMenu.addEventListener('click',()=>{
        const opened=adminSidebar.classList.contains('open');
        if(opened) closeAdminMenu(); else openAdminMenu();
    });
}
if(adminOverlay) adminOverlay.addEventListener('click',closeAdminMenu);
if(adminSidebar) adminSidebar.querySelectorAll('a').forEach(link=>link.addEventListener('click',()=>{
    closeAdminMenu();
    const target=(link.getAttribute('href')||'').split('/').pop();
    adminSidebar.querySelectorAll('a[href]').forEach(item=>item.classList.toggle('active',(item.getAttribute('href')||'').split('/').pop()===target));
}));
window.addEventListener('resize',()=>{if(window.innerWidth>760) closeAdminMenu()});

// ĐĂNG XUẤT KHỎI TRANG QUẢN TRỊ
const logoutButton=document.getElementById('adminLogout');
if(logoutButton) logoutButton.addEventListener('click',()=>{
    localStorage.removeItem('yunaCurrentUser');
    window.location.href='../../nguoi_dung/html/dang-nhap.html';
});

// HIỂN THỊ NGÀY HIỆN TẠI
const todayLabel=document.getElementById('todayLabel');
if(todayLabel) todayLabel.textContent=new Intl.DateTimeFormat('vi-VN',{dateStyle:'long'}).format(new Date());
