
/* =====================================
   QUISHGUARD INTERCEPT
   HOMEPAGE JAVASCRIPT
===================================== */


// AUTOMATIC COPYRIGHT YEAR

document.addEventListener("DOMContentLoaded", function () {

    const yearElement = document.getElementById("currentYear");

    if (yearElement) {

        yearElement.textContent = new Date().getFullYear();

    }

});


// BUTTON CLICK EFFECT

document.querySelectorAll(".login-btn, .register-btn")
.forEach(function (button) {

    button.addEventListener("click", function () {

        this.style.transform = "scale(0.97)";

        setTimeout(() => {

            this.style.transform = "";

        }, 150);

    });

});


// SMOOTH SCROLLING

document.querySelectorAll('a[href^="#"]').forEach(function (link) {

    link.addEventListener("click", function (event) {

        const targetId = this.getAttribute("href");

        if (targetId === "#") return;

        const target = document.querySelector(targetId);

        if (target) {

            event.preventDefault();

            target.scrollIntoView({

                behavior: "smooth"

            });

        }

    });

});
