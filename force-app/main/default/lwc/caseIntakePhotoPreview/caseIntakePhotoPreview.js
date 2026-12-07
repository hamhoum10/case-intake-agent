import { LightningElement, api } from 'lwc';
import { NavigationMixin } from 'lightning/navigation';

/** Renders a CaseIntake_PhotoPreview action output as an image in the Agentforce chat. */
export default class CaseIntakePhotoPreview extends NavigationMixin(LightningElement) {
    @api value;
    loadFailed = false;

    get hasPhoto() {
        return this.value && this.value.imageUrl;
    }

    handleError() {
        this.loadFailed = true;
    }

    openFile() {
        this[NavigationMixin.Navigate]({
            type: 'standard__namedPage',
            attributes: { pageName: 'filePreview' },
            state: { selectedRecordId: this.value.contentDocumentId }
        });
    }
}
