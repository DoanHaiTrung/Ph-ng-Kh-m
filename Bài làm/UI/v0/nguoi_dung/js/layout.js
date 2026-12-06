// KHỞI TẠO THÔNG TIN TÀI KHOẢN TRÊN THANH ĐIỀU HƯỚNG
const currentUser=JSON.parse(localStorage.getItem('yunaCurrentUser')||'null');
if(!currentUser){
    window.location.href='dang-nhap.html';
}else{
    document.getElementById('headerUser').textContent=currentUser.name;
    document.getElementById('accountName').textContent=currentUser.name;
    document.getElementById('dropdownName').textContent=currentUser.name;
}

// ĐÓNG / MỞ MENU TÀI KHOẢN
const accountToggle=document.getElementById('accountToggle');
const accountDropdown=document.getElementById('accountDropdown');
accountToggle.addEventListener('click',()=>accountDropdown.classList.toggle('open'));
document.addEventListener('click',event=>{
    if(!event.target.closest('.account-menu')) accountDropdown.classList.remove('open');
});

// ĐĂNG XUẤT
document.getElementById('logoutButton').addEventListener('click',function(){
    localStorage.removeItem('yunaCurrentUser');
    window.location.href='dang-nhap.html';
});

// HIỂN THỊ NGÀY HIỆN TẠI
document.getElementById('todayLabel').textContent=new Intl.DateTimeFormat('vi-VN',{dateStyle:'long'}).format(new Date());
