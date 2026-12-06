// Lọc nội dung HTML động để ngăn script/inline event handler gây XSS.
(()=>{const d=Object.getOwnPropertyDescriptor(Element.prototype,'innerHTML');if(!d||!d.set||Element.prototype.__yunaSafeHTML)return;Object.defineProperty(Element.prototype,'__yunaSafeHTML',{value:true});Object.defineProperty(Element.prototype,'innerHTML',{configurable:true,enumerable:d.enumerable,get(){return d.get.call(this)},set(v){const x=new DOMParser().parseFromString('<body>'+String(v??'')+'</body>','text/html');x.querySelectorAll('script,iframe,object,embed,base').forEach(n=>n.remove());x.body.querySelectorAll('*').forEach(n=>[...n.attributes].forEach(a=>{const k=a.name.toLowerCase(),z=a.value.trim().toLowerCase();if(k.startsWith('on')||(['href','src','xlink:href'].includes(k)&&z.startsWith('javascript:')))n.removeAttribute(a.name)}));d.set.call(this,x.body.innerHTML)}});})();
// CHUYỂN ĐỔI HỘP ĐĂNG NHẬP / ĐĂNG KÝ TRÊN CÙNG MỘT TRANG
const loginForm = document.getElementById('loginForm');
const registerForm = document.getElementById('registerForm');
const showRegister = document.getElementById('showRegister');
const showLogin = document.getElementById('showLogin');

// Chỉ ẩn/hiện hộp biểu mẫu, không điều hướng sang trang HTML khác.
function showAuthForm(formName) {
    const isRegister = formName === 'register';

    loginForm.classList.toggle('is-hidden', isRegister);
    registerForm.classList.toggle('is-hidden', !isRegister);

    // Cập nhật tiêu đề tab và hash để có thể mở thẳng hộp đăng ký.
    document.title = isRegister ? 'Đăng ký | Yuna Clinic' : 'Đăng nhập | Yuna Clinic';
    history.replaceState(null, '', isRegister ? '#register' : '#login');
}

if (showRegister) {
    showRegister.addEventListener('click', function (event) {
        event.preventDefault();
        showAuthForm('register');
    });
}

if (showLogin) {
    showLogin.addEventListener('click', function (event) {
        event.preventDefault();
        showAuthForm('login');
    });
}

// Cho phép mở dang-nhap.html#register trực tiếp.
if (window.location.hash === '#register') {
    showAuthForm('register');
}

// XỬ LÝ HIỂN THỊ / ẨN MẬT KHẨU
document.querySelectorAll('[data-toggle]').forEach(function (button) {
    button.addEventListener('click', function () {
        const field = document.getElementById(button.dataset.toggle);
        field.type = field.type === 'password' ? 'text' : 'password';
    });
});

// LẤY DANH SÁCH TÀI KHOẢN DEMO TỪ LOCAL STORAGE
function getAccounts() {
    const accounts = JSON.parse(localStorage.getItem('yunaAccounts') || '[]');
    const samples = [
        {username:'letan',name:'Lê Thu Hà',password:'123456',role:'LETAN',verified:true},
        {username:'bacsi',name:'BS. Nguyễn Minh Anh',password:'123456',role:'BACSI',verified:true},
        {username:'duocsi',name:'Trần Quốc Bảo',password:'123456',role:'DUOCSI',verified:true}
    ];
    samples.forEach(sample => { if (!accounts.some(a => a.username === sample.username)) accounts.push(sample); });
    localStorage.setItem('yunaAccounts', JSON.stringify(accounts));
    return accounts.filter(account=>!account.deletedAt);
}

// XỬ LÝ ĐĂNG KÝ TÀI KHOẢN BỆNH NHÂN
if (registerForm) {
    registerForm.addEventListener('submit', function (event) {
        event.preventDefault();

        const name = document.getElementById('fullName').value.trim();
        const contact = document.getElementById('registerContact').value.trim();
        const username = document.getElementById('registerUsername').value.trim();
        const password = document.getElementById('registerPassword').value;
        const accounts = getAccounts();
        const message = document.getElementById('registerMessage');

        if (accounts.some(account => account.username.toLowerCase() === username.toLowerCase())) {
            message.textContent = 'Tên đăng nhập đã tồn tại.';
            return;
        }

        const patientId='BN'+Date.now().toString().slice(-7);
        accounts.push({name,contact,username,password,patientId,role:'BENHNHAN',verified:false});
        const patients=JSON.parse(localStorage.getItem('yunaPatients')||'[]');patients.push({id:patientId,patientId,username,name,phone:contact,createdAt:new Date().toISOString(),status:'Chờ xác thực'});localStorage.setItem('yunaPatients',JSON.stringify(patients));

        localStorage.setItem('yunaAccounts', JSON.stringify(accounts));
        localStorage.setItem('yunaCurrentUser', JSON.stringify({
            name: name,
            username: username,
            patientId: patientId,
            role: 'BENHNHAN',
            verified: false
        }));

        message.textContent = 'Đăng ký thành công! Đang chuyển đến hồ sơ cá nhân...';
        setTimeout(function () {
            window.location.href = 'thong-tin-ca-nhan.html';
        }, 700);
    });
}

// XỬ LÝ ĐĂNG NHẬP VÀ KIỂM TRA VAI TRÒ
if (loginForm) {
    loginForm.addEventListener('submit', function (event) {
        event.preventDefault();

        const username = document.getElementById('loginName').value.trim();
        const password = document.getElementById('loginPassword').value;
        const message = document.getElementById('loginMessage');
        const accounts = getAccounts();
        let account = null;

        if (username === 'admin' && password === '123456') {
            account = {
                name: 'BS. Mỹ Duyên',
                username: 'admin',
                role: 'ADMIN',
                verified: true
            };
        } else {
            account = accounts.find(function (item) {
                return item.username === username && item.password === password;
            });
        }

        if (!account) {
            message.textContent = 'Tên đăng nhập hoặc mật khẩu không chính xác.';
            return;
        }

        localStorage.setItem('yunaCurrentUser', JSON.stringify(account));
        const auditRows=JSON.parse(localStorage.getItem('yunaAudit')||'[]');
        auditRows.unshift({who:account.name||account.username,role:account.role,action:'Đăng nhập',at:new Date().toLocaleString('vi-VN'),oldV:'',newV:'Thành công'});
        localStorage.setItem('yunaAudit',JSON.stringify(auditRows.slice(0,1000)));

        if (document.getElementById('rememberMe').checked) {
            localStorage.setItem('yunaRemember', 'true');
        }

        message.textContent = 'Đăng nhập thành công. Đang kiểm tra quyền truy cập...';

        setTimeout(function () {
            if (['ADMIN', 'LETAN', 'BACSI', 'DUOCSI'].includes(account.role)) {
                window.location.href = '../../quan_tri/html/tong-quan.html';
            } else if (!account.verified) {
                window.location.href = 'thong-tin-ca-nhan.html';
            } else {
                window.location.href = 'trang-chu.html';
            }
        }, 450);
    });
}

// Không cho phép tự đặt lại mật khẩu chỉ bằng username ở bản frontend.
const forgot = document.getElementById('forgotPassword');
if (forgot) {
    forgot.addEventListener('click', function (event) {
        event.preventDefault();
        document.getElementById('loginMessage').textContent = 'Chức năng đặt lại mật khẩu cần xác minh qua email/OTP từ máy chủ. Vui lòng liên hệ quản trị viên; hệ thống demo không tự đổi mật khẩu.';
    });
}
