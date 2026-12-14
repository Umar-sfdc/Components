public with sharing class AccountExtensionController {
    private final ApexPages.StandardController stdCon;
    public Account account {set; get;}

    public AccountExtensionController(ApexPages.StandardController stdController) {
        this.stdCon = stdController;

        if(!Test.isRunningTest()){
            this.stdCon.addFields(new List<String>{
                'Name',
                'Industry',
                'Site',
                'Type',
                'Fax',
                'Phone',
                'Rating',
                'Ownership',
                'AccountNumber',
                'BillingAddress',
                'ShippingAddress',
                'AnnualRevenue'
            });
        }

        this.account = (Account) this.stdCon.getRecord();
    }

    public PageReference save() {
        if(account.Rating == 'Hot' && String.isBlank(account.AccountNumber)) {
            ApexPages.addMessage(new ApexPages.Message(ApexPages.Severity.ERROR, 'Account Number is required when Rating is Hot!'));
        }

        return stdCon.save();
    }

    public PageReference cancel() {
        return ApexPages.currentPage();
    }
}