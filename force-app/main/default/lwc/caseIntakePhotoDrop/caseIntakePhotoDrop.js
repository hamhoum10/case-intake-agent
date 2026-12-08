import { LightningElement, track } from 'lwc';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import savePhoto from '@salesforce/apex/CaseIntake_PhotoDrop.savePhoto';
import recentPhotos from '@salesforce/apex/CaseIntake_PhotoDrop.recentPhotos';

const IMAGE_EXT = /\.(jpe?g|png|gif|webp|heic|bmp)$/i;
// Keep the Apex payload well under the request size limit: larger photos are shrunk first.
const MAX_BYTES = 2.5 * 1024 * 1024;
const MAX_SIDE = 2000;

export default class CaseIntakePhotoDrop extends LightningElement {
    @track photos = [];
    dragging = false;
    busy = false;
    error;

    connectedCallback() {
        // Listen on the whole window: a photo dropped anywhere on the page, including the
        // Agentforce chat panel, is saved here instead of the browser opening it in a new tab.
        this.onDragOver = (e) => {
            if (this.hasFiles(e)) {
                e.preventDefault();
                e.dataTransfer.dropEffect = 'copy';
                this.dragging = true;
            }
        };
        this.onDragLeave = (e) => {
            if (!e.relatedTarget) this.dragging = false;
        };
        this.onDrop = (e) => {
            if (!this.hasFiles(e)) return;
            e.preventDefault();
            this.dragging = false;
            this.handleFiles(e.dataTransfer.files);
        };
        window.addEventListener('dragover', this.onDragOver);
        window.addEventListener('dragleave', this.onDragLeave);
        window.addEventListener('drop', this.onDrop);
        this.loadRecent();
    }

    disconnectedCallback() {
        window.removeEventListener('dragover', this.onDragOver);
        window.removeEventListener('dragleave', this.onDragLeave);
        window.removeEventListener('drop', this.onDrop);
    }

    get zoneClass() {
        return 'zone' + (this.dragging ? ' zone_active' : '');
    }

    get hasPhotos() {
        return this.photos.length > 0;
    }

    hasFiles(e) {
        const types = e.dataTransfer && e.dataTransfer.types;
        return !!types && Array.from(types).includes('Files');
    }

    async loadRecent() {
        try {
            const list = await recentPhotos({ maxCount: 5 });
            this.photos = list.map((p) => this.decorate(p));
        } catch (err) {
            this.error = this.message(err);
        }
    }

    handlePick() {
        this.template.querySelector('input[type=file]').click();
    }

    handleInput(e) {
        this.handleFiles(e.target.files);
        e.target.value = null;
    }

    async handleFiles(fileList) {
        const files = Array.from(fileList || []).filter((f) => IMAGE_EXT.test(f.name) || (f.type || '').startsWith('image/'));
        if (!files.length) {
            this.toast('Not a photo', 'Drop a JPG, PNG, GIF, WEBP or HEIC file.', 'warning');
            return;
        }
        this.busy = true;
        this.error = undefined;
        const saved = [];
        for (const file of files) {
            try {
                const { name, base64 } = await this.prepare(file);
                const photo = await savePhoto({ fileName: name, base64Data: base64 });
                saved.push(this.decorate(photo));
            } catch (err) {
                this.error = file.name + ': ' + this.message(err);
            }
        }
        this.busy = false;
        if (saved.length) {
            this.photos = [...saved.reverse(), ...this.photos.filter((p) => !saved.some((s) => s.contentDocumentId === p.contentDocumentId))].slice(0, 5);
            const what = saved.length === 1 ? '"' + saved[0].title + '"' : saved.length + ' photos';
            this.toast(
                'Photo saved',
                what + ' is in your Files. Tell the agent "use my latest photo" (or paste the copied text) and it will read it.',
                'success'
            );
            this.copy(saved[0].agentText, true);
        }
    }

    // Shrink big photos in the browser so they fit in one Apex call.
    async prepare(file) {
        if (file.size <= MAX_BYTES) {
            return { name: file.name, base64: await this.toBase64(file) };
        }
        const bitmap = await createImageBitmap(file);
        const scale = Math.min(1, MAX_SIDE / Math.max(bitmap.width, bitmap.height));
        const canvas = document.createElement('canvas');
        canvas.width = Math.round(bitmap.width * scale);
        canvas.height = Math.round(bitmap.height * scale);
        canvas.getContext('2d').drawImage(bitmap, 0, 0, canvas.width, canvas.height);
        const blob = await new Promise((resolve) => canvas.toBlob(resolve, 'image/jpeg', 0.85));
        const name = file.name.replace(/\.[^.]+$/, '') + '.jpg';
        return { name, base64: await this.toBase64(blob) };
    }

    toBase64(blob) {
        return new Promise((resolve, reject) => {
            const reader = new FileReader();
            reader.onload = () => resolve(String(reader.result).split(',')[1]);
            reader.onerror = () => reject(reader.error);
            reader.readAsDataURL(blob);
        });
    }

    decorate(p) {
        return {
            ...p,
            agentText: 'Use the photo "' + p.title + '" (id ' + p.contentDocumentId + ')',
            fileUrl: '/lightning/r/ContentDocument/' + p.contentDocumentId + '/view'
        };
    }

    handleCopy(e) {
        const p = this.photos.find((x) => x.contentDocumentId === e.currentTarget.dataset.id);
        if (p) this.copy(p.agentText, false);
    }

    async copy(text, quiet) {
        try {
            await navigator.clipboard.writeText(text);
            if (!quiet) this.toast('Copied', 'Paste it in the agent chat: ' + text, 'info');
        } catch (e) {
            if (!quiet) this.toast('Copy this into the chat', text, 'info');
        }
    }

    toast(title, message, variant) {
        this.dispatchEvent(new ShowToastEvent({ title, message, variant }));
    }

    message(err) {
        return (err && err.body && err.body.message) || (err && err.message) || 'Something went wrong.';
    }
}
