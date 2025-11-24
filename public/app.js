// Get API base URL from environment or use current origin
const API_BASE_URL = window.location.origin;

// DOM elements
const form = document.getElementById('userForm');
const messageDiv = document.getElementById('message');
const usersListDiv = document.getElementById('usersList');
const submitBtn = form.querySelector('.submit-btn');
const btnText = submitBtn.querySelector('.btn-text');
const loader = submitBtn.querySelector('.loader');

// Show message
function showMessage(message, type) {
    messageDiv.textContent = message;
    messageDiv.className = `message ${type}`;
    messageDiv.style.display = 'block';
    
    // Hide message after 5 seconds
    setTimeout(() => {
        messageDiv.style.display = 'none';
    }, 5000);
}

// Load all users
async function loadUsers() {
    try {
        const response = await fetch(`${API_BASE_URL}/api/users`);
        const result = await response.json();
        
        if (result.success && result.data.length > 0) {
            displayUsers(result.data);
        } else {
            usersListDiv.innerHTML = '<p class="no-users">No users registered yet</p>';
        }
    } catch (error) {
        console.error('Error loading users:', error);
        usersListDiv.innerHTML = '<p class="no-users">Error loading users</p>';
    }
}

// Display users
function displayUsers(users) {
    usersListDiv.innerHTML = users.map(user => `
        <div class="user-card">
            <h3>${user.username}</h3>
            <p><strong>Name:</strong> ${user.firstname} ${user.lastname}</p>
            <p><strong>Created:</strong> ${new Date(user.createdAt).toLocaleString()}</p>
            <p class="user-id">ID: ${user.id}</p>
        </div>
    `).join('');
}

// Handle form submission
form.addEventListener('submit', async (e) => {
    e.preventDefault();
    
    // Get form data
    const formData = {
        username: document.getElementById('username').value.trim(),
        firstname: document.getElementById('firstname').value.trim(),
        lastname: document.getElementById('lastname').value.trim()
    };
    
    // Validate form data
    if (!formData.username || !formData.firstname || !formData.lastname) {
        showMessage('All fields are required', 'error');
        return;
    }
    
    // Disable submit button and show loader
    submitBtn.disabled = true;
    btnText.textContent = 'Submitting...';
    loader.style.display = 'inline-block';
    
    try {
        const response = await fetch(`${API_BASE_URL}/api/users`, {
            method: 'POST',
            headers: {
                'Content-Type': 'application/json'
            },
            body: JSON.stringify(formData)
        });
        
        const result = await response.json();
        
        if (response.ok && result.success) {
            showMessage('User registered successfully!', 'success');
            form.reset();
            loadUsers(); // Reload user list
        } else {
            showMessage(result.message || 'Failed to register user', 'error');
        }
    } catch (error) {
        console.error('Error submitting form:', error);
        showMessage('Network error. Please try again.', 'error');
    } finally {
        // Re-enable submit button and hide loader
        submitBtn.disabled = false;
        btnText.textContent = 'Submit';
        loader.style.display = 'none';
    }
});

// Load users on page load
document.addEventListener('DOMContentLoaded', () => {
    loadUsers();
    
    // Refresh users list every 10 seconds
    setInterval(loadUsers, 10000);
});

