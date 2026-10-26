"""
URL configuration for evalsmart_backend project.

The `urlpatterns` list routes URLs to views. For more information please see:
    https://docs.djangoproject.com/en/6.0/topics/http/urls/
Examples:
Function views
    1. Add an import:  from my_app import views
    2. Add a URL to urlpatterns:  path('', views.home, name='home')
Class-based views
    1. Add an import:  from other_app.views import Home
    2. Add a URL to urlpatterns:  path('', Home.as_view(), name='home')
Including another URLconf
    1. Import the include() function: from django.urls import include, path
    2. Add a URL to urlpatterns:  path('blog/', include('blog.urls'))
"""
from django.contrib import admin
from django.urls import path, include
from django.conf import settings
from django.conf.urls.static import static
from accounts.document_views import deny_public_requirements, serve_public_media
from exams.views import school_branding_logo

urlpatterns = [
    path('media/admission_requirements/<path:path>', deny_public_requirements),
    # The logo is stored in the database; this route serves it in development
    # and on Render before the DEBUG-only media files below.
    path('media/school_branding/<path:filename>', school_branding_logo, name='school-branding-logo'),
    path('admin/', admin.site.urls),
    path('api/accounts/', include('accounts.urls')),
    path('api/exams/', include('exams.urls')),
    path('api/subjects/', include('subjects.urls')),
]

if settings.DEBUG:
    urlpatterns += static(
        settings.MEDIA_URL,
        view=serve_public_media,
        document_root=settings.MEDIA_ROOT,
    )
