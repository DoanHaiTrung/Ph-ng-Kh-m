// Lọc nội dung HTML động để ngăn script/inline event handler gây XSS.
(()=>{const d=Object.getOwnPropertyDescriptor(Element.prototype,'innerHTML');if(!d||!d.set||Element.prototype.__yunaSafeHTML)return;Object.defineProperty(Element.prototype,'__yunaSafeHTML',{value:true});Object.defineProperty(Element.prototype,'innerHTML',{configurable:true,enumerable:d.enumerable,get(){return d.get.call(this)},set(v){const x=new DOMParser().parseFromString('<body>'+String(v??'')+'</body>','text/html');x.querySelectorAll('script,iframe,object,embed,base').forEach(n=>n.remove());x.body.querySelectorAll('*').forEach(n=>[...n.attributes].forEach(a=>{const k=a.name.toLowerCase(),z=a.value.trim().toLowerCase();if(k.startsWith('on')||(['href','src','xlink:href'].includes(k)&&z.startsWith('javascript:')))n.removeAttribute(a.name)}));d.set.call(this,x.body.innerHTML)}});})();
// HIỂN THỊ THÔNG BÁO NHANH
function showToast(message){
    const toast=document.getElementById('toast');
    if(!toast) return;
    toast.textContent=message;
    toast.classList.add('show');
    setTimeout(()=>toast.classList.remove('show'),2600);
}
document.querySelectorAll('[data-toast]').forEach(button=>{
    button.addEventListener('click',()=>showToast(button.dataset.toast));
});

// TỰ ĐỘNG ĐIỀN THÔNG TIN TÀI KHOẢN VÀO HỒ SƠ
const profileForm=document.getElementById('profileForm');
if(profileForm){
    const user=JSON.parse(localStorage.getItem('yunaCurrentUser')||'{}');
    const profile=JSON.parse(localStorage.getItem('yunaProfile')||'{}');
    document.getElementById('profileName').value=profile.name||user.name||'';
    ['Dob','Gender','Phone','Email','Cccd','Address'].forEach(key=>{
        const field=document.getElementById('profile'+key);
        if(field&&profile[key.toLowerCase()]) field.value=profile[key.toLowerCase()];
    });
    document.getElementById('emergencyName').value=profile.emergencyName||'';
    document.getElementById('emergencyPhone').value=profile.emergencyPhone||'';
    if(user.verified) document.getElementById('verificationStatus').textContent='Đã xác thực';
    profileForm.addEventListener('submit',event=>{
        event.preventDefault();
        const data={
            name:document.getElementById('profileName').value.trim(),
            dob:document.getElementById('profileDob').value,
            gender:document.getElementById('profileGender').value,
            phone:document.getElementById('profilePhone').value.trim(),
            email:document.getElementById('profileEmail').value.trim(),
            cccd:document.getElementById('profileCccd').value.trim(),
            address:document.getElementById('profileAddress').value.trim(),
            emergencyName:document.getElementById('emergencyName').value.trim(),
            emergencyPhone:document.getElementById('emergencyPhone').value.trim()
        };
        if(!data.name||!data.dob||!data.gender||!data.phone||!data.address){
            document.getElementById('profileMessage').textContent='Vui lòng điền các trường bắt buộc.';
            return;
        }
        const patients=JSON.parse(localStorage.getItem('yunaPatients')||'[]');let patient=patients.find(x=>x.username===user.username||x.name===user.name);if(!patient){patient={id:'BN'+Date.now().toString().slice(-7),patientId:'',username:user.username,createdAt:new Date().toISOString()};patient.patientId=patient.id;patients.push(patient)}Object.assign(patient,data,{name:data.name,phone:data.phone});localStorage.setItem('yunaPatients',JSON.stringify(patients));data.id=patient.id;localStorage.setItem('yunaProfile',JSON.stringify(data));
        const updated={...user,name:data.name,patientId:patient.id,verified:true};
        localStorage.setItem('yunaCurrentUser',JSON.stringify(updated));
        document.getElementById('verificationStatus').textContent='Đã xác thực';
        document.getElementById('profileMessage').textContent='Đã lưu hồ sơ và xác thực thông tin thành công (demo).';
        showToast('Hồ sơ cá nhân đã được cập nhật.');
    });
}

// CHẶN CÁC CHỨC NĂNG CẦN HỒ SƠ ĐẦY ĐỦ
const protectedPages=['dat-lich.html','lich-su-kham.html','don-thuoc.html','hoa-don.html'];
const pageName=window.location.pathname.split('/').pop();
const activeUser=JSON.parse(localStorage.getItem('yunaCurrentUser')||'{}');
if(protectedPages.includes(pageName)&&activeUser.role==='BENHNHAN'&&!activeUser.verified){
    showToast('Vui lòng xác thực thông tin cá nhân trước.');
    setTimeout(()=>window.location.href='thong-tin-ca-nhan.html',900);
}

// TẠO YÊU CẦU ĐẶT LỊCH DEMO
const appointmentForm=document.getElementById('appointmentForm');
if(appointmentForm){
    const dateInput=document.getElementById('appointmentDate');
    const selects=appointmentForm.querySelectorAll('select'),specialtySelect=selects[0],doctorSelect=selects[1],timeSelect=selects[2];
    dateInput.min=new Date().toISOString().split('T')[0];
    const doctorNames=[...new Set(JSON.parse(localStorage.getItem('yunaAccounts')||'[]').filter(x=>x.role==='BACSI'&&!x.deletedAt).map(x=>x.name).concat(['BS. Nguyễn Minh Anh','BS. Trần Thu Hà']))];
    const refreshDoctors=()=>{let keep=doctorSelect.value,ap=JSON.parse(localStorage.getItem('yunaAppointments')||'[]');let allowed=doctorNames.filter(d=>!ap.some(x=>x.doctor===d&&x.specialty===specialtySelect.value&&x.date===dateInput.value&&['Đã hủy','Không đến'].includes(x.status)===false&&x.time==='__FULL__'));doctorSelect.innerHTML='<option value="">Chọn bác sĩ</option>'+allowed.map(d=>`<option>${d}</option>`).join('');if(allowed.includes(keep))doctorSelect.value=keep;};
    const refreshTimes=()=>{let day=dateInput.value?new Date(dateInput.value+'T12:00:00').getDay():null,sch=(JSON.parse(localStorage.getItem('yunaDoctorSchedules')||'[]')).find(x=>x.doctor===doctorSelect.value&&+x.day===day),slots=['08:00','08:30','09:00','09:30','10:00','10:30','14:00','14:30','15:00','15:30','16:00'];if(sch)slots=slots.filter(t=>t>=sch.start&&t<sch.end);let booked=JSON.parse(localStorage.getItem('yunaAppointments')||'[]').filter(x=>x.doctor===doctorSelect.value&&x.date===dateInput.value&&!['Đã hủy','Không đến'].includes(x.status)).map(x=>x.time);timeSelect.innerHTML='<option value="">Chọn giờ còn trống</option>'+slots.filter(t=>!booked.includes(t)).map(t=>`<option>${t}</option>`).join('');};
    specialtySelect.addEventListener('change',refreshDoctors);dateInput.addEventListener('change',()=>{refreshDoctors();refreshTimes()});doctorSelect.addEventListener('change',refreshTimes);
    appointmentForm.addEventListener('submit',event=>{
        event.preventDefault();
        const user = JSON.parse(localStorage.getItem('yunaCurrentUser') || '{}');
        const appointments = JSON.parse(localStorage.getItem('yunaAppointments') || '[]');
        const data = new FormData(appointmentForm);
        const getVal = (id) => document.getElementById(id)?.value || '';
        const appointment = {
            id: 'LH' + Date.now().toString().slice(-7),
            username: user.username || '', patientId:user.patientId||JSON.parse(localStorage.getItem('yunaProfile')||'{}').id||'', patient: user.name || getVal('patientName') || '',
            specialty: appointmentForm.querySelectorAll('select')[0]?.value || '',
            doctor: appointmentForm.querySelectorAll('select')[1]?.value || '',
            date: getVal('appointmentDate'), time: appointmentForm.querySelectorAll('select')[2]?.value || '',
            reason: appointmentForm.querySelector('textarea')?.value || '', status: 'Chờ xác nhận', createdAt:new Date().toISOString()
        };
        if (!appointment.patient || !appointment.date || !appointment.time) {
            document.getElementById('appointmentMessage').textContent='Vui lòng nhập đủ họ tên, ngày và giờ khám.';
            return;
        }
        const day=new Date(appointment.date+'T12:00:00').getDay(),schedule=(JSON.parse(localStorage.getItem('yunaDoctorSchedules')||'[]')).find(x=>x.doctor===appointment.doctor&&+x.day===day);if(schedule&&(appointment.time<schedule.start||appointment.time>=schedule.end)){document.getElementById('appointmentMessage').textContent='Bác sĩ không làm việc trong khung giờ này.';return;}const clash = appointments.some(item => item.doctor === appointment.doctor && item.date === appointment.date && item.time === appointment.time && !['Đã hủy','Không đến'].includes(item.status));
        if (clash) { document.getElementById('appointmentMessage').textContent='Bác sĩ đã có lịch ở khung giờ này. Vui lòng chọn giờ khác.'; return; }
        appointments.push(appointment);
        localStorage.setItem('yunaAppointments', JSON.stringify(appointments));const notices=JSON.parse(localStorage.getItem('yunaNotifications')||'[]');notices.push({user:user.username,text:'Đã gửi yêu cầu đặt lịch '+appointment.id,at:new Date().toLocaleString('vi-VN'),read:false});localStorage.setItem('yunaNotifications',JSON.stringify(notices));
        document.getElementById('appointmentMessage').textContent='Đã tạo lịch hẹn ' + appointment.id + '. Trạng thái: Chờ xác nhận.';
        showToast('Gửi yêu cầu đặt lịch thành công.');
        appointmentForm.reset();
    });
}
