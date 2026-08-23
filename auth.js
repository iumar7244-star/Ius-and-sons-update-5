const $ = id => document.getElementById(id);

// tab switching
$("tabLogin").onclick = () => { $("tabLogin").classList.add("active"); $("tabRegister").classList.remove("active"); $("loginForm").style.display = "block"; $("registerForm").style.display = "none"; };
$("tabRegister").onclick = () => { $("tabRegister").classList.add("active"); $("tabLogin").classList.remove("active"); $("registerForm").style.display = "block"; $("loginForm").style.display = "none"; };

// if already signed in, go straight to dashboard
supabase.auth.getSession().then(({ data }) => { if (data.session) window.location.href = "dashboard.html"; });

$("registerBtn").onclick = async () => {
  const school = $("regSchool").value.trim();
  const location = $("regLocation").value.trim();
  const fullName = $("regName").value.trim();
  const email = $("regEmail").value.trim();
  const password = $("regPassword").value;
  $("registerMsg").textContent = "";

  if (!school || !fullName || !email || password.length < 6) {
    $("registerMsg").textContent = "Please fill every field. Password needs at least 6 characters.";
    return;
  }
  $("registerBtn").disabled = true; $("registerBtn").textContent = "Creating account...";

  // 1) create the auth user
  const { data: signUp, error: signUpErr } = await supabase.auth.signUp({ email, password });
  if (signUpErr) { $("registerMsg").textContent = signUpErr.message; $("registerBtn").disabled = false; $("registerBtn").textContent = "Create School Account"; return; }

  const userId = signUp.user?.id;
  if (!userId) {
    $("registerMsg").textContent = "Check your email to confirm your account, then sign in.";
    $("registerBtn").disabled = false; $("registerBtn").textContent = "Create School Account";
    return;
  }

  // 2) create the school row
  const { data: schoolRow, error: schoolErr } = await supabase.from("schools")
    .insert({ name: school, location, owner_id: userId }).select().single();
  if (schoolErr) { $("registerMsg").textContent = schoolErr.message; $("registerBtn").disabled = false; $("registerBtn").textContent = "Create School Account"; return; }

  // 3) create the profile linking this user to the school as admin
  const { error: profileErr } = await supabase.from("profiles")
    .insert({ id: userId, school_id: schoolRow.id, full_name: fullName, role: "admin" });
  if (profileErr) { $("registerMsg").textContent = profileErr.message; $("registerBtn").disabled = false; $("registerBtn").textContent = "Create School Account"; return; }

  window.location.href = "dashboard.html";
};

$("loginBtn").onclick = async () => {
  const email = $("loginEmail").value.trim();
  const password = $("loginPassword").value;
  $("loginMsg").textContent = "";
  $("loginBtn").disabled = true; $("loginBtn").textContent = "Signing in...";

  const { error } = await supabase.auth.signInWithPassword({ email, password });
  if (error) { $("loginMsg").textContent = error.message; $("loginBtn").disabled = false; $("loginBtn").textContent = "Sign In"; return; }

  window.location.href = "dashboard.html";
};
