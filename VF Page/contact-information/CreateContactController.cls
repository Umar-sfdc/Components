public with sharing class CreateContactController {

    public Contact contact { set; get; }

    public CreateContactController() {
        Id conId = ApexPages.currentPage().getParameters().get('id');

        if(conId != null) {
            contact = [ SELECT Id, Name, Phone, Email, Fax, LeadSource, Department, Title
                        FROM Contact
                        WHERE Id =: conId

            ];

            } else {
                contact = new Contact();
            }
    }


    public PageReference save() {
        try {
            if (contact != null && contact.Id == null) {
                upsert as user contact;
                ApexPages.addMessage(new ApexPages.Message(ApexPages.Severity.CONFIRM, 'Contact is Successfully Created!'));
            } else if (contact != null && contact.Id != null) {update contact;
                ApexPages.addMessage(new ApexPages.Message(ApexPages.Severity.CONFIRM, 'Contact is Successfully Updated!'));    
            }
        } catch(DMLException e) {
                ApexPages.addMessage(new ApexPages.Message(ApexPages.Severity.ERROR, e.getMessage()));
        }
        return null;            // on the same page.
    }
}