
# Cross-Site Request Forgery (CSRF)

**Cross-Site Request Forgery (CSRF)** is a web security vulnerability in which a malicious website tricks a user's browser into performing an unwanted action on a trusted application where the user is currently logged in.

## How It Works

1. **Authentication:** You log in to a trusted website (such as Salesforce or your bank), and your browser stores an active session cookie.

2. **The Trap:** While still logged in, you visit a malicious website or click a disguised link/image in an email.

3. **Forged Request:** The malicious page silently sends an HTTP request (such as a GET request or hidden POST request) to the trusted website.

4. **Automatic Cookie Attachment:** Because your browser automatically attaches the active session cookie to requests sent to that domain, the server assumes that you intentionally triggered the action.

## Why It Matters in Salesforce Visualforce

A classic Visualforce security risk occurs when developers execute database-modifying logic (DML operations such as `insert`, `update`, or `delete`) inside the `<apex:page action="{!doDml}">` attribute.

### How the Attack Happens

- Opening a Visualforce page executes an HTTP GET request during the initial page load.
- An attacker could send a victim a malicious link, such as `/apex/YourPage?id=....`.
- When the victim clicks the link, the Apex action method executes automatically.
- If the method contains DML operations, it can modify database records without the user explicitly clicking a confirmation button.

**Result:** An attacker can potentially trigger unauthorized actions using the victim's authenticated session.

## How It Is Prevented

### 1. Anti-CSRF Tokens

Salesforce automatically generates and validates hidden cryptographic tokens in `<apex:form>` submissions and standard action links.

These tokens help ensure that the request originated from a legitimate page associated with the user's session rather than an external malicious website.

### 2. Safe GET Requests

- Never execute DML operations inside an `<apex:page action="...">` method during the initial page load.
- Restrict page action methods to read-only initialization logic or URL redirects.
- Perform database modifications through explicit user actions, such as submitting a form.

## Key Takeaway

> **Never perform DML operations during an HTTP GET request.** Use GET requests for retrieving data and POST requests with appropriate CSRF protection for modifying data.

## The Vulnerable Pattern

Here is a practical Visualforce and Apex demonstration showing how a CSRF vulnerability happens on page load (GET request) and how to fix it using `<apex:form>` (POST submission with Salesforce's automatic anti-CSRF token).

When a developer binds a database-modifying method (DML) to `<apex:page action="{!...}">`, simply opening the URL `/apex/VulnerableDeactivatePage?id=001...` executes the DML immediately. An attacker can hide that URL inside an `<img>` tag or link on another website to silently deactivate records while an admin is logged in.

**Apex Controller:** `VulnerableAccountController.cls`

```java
public with sharing class VulnerableAccountController {
    public Account acc { get; set; }

    public VulnerableAccountController() {
        Id accId = ApexPages.currentPage().getParameters().get('id');
        if (accId != null) {
            acc = [SELECT Id, Name, Active__c FROM Account WHERE Id = :accId LIMIT 1];
        }
    }

    // ❌ VULNERABLE: Called automatically on HTTP GET when the page opens
    public PageReference deactivateAccountOnLoad() {
        if (acc != null) {
            acc.Active__c = 'No';
            update acc; // Database altered without explicit POST confirmation!
        }
        return null;
    }
}
```
**Visualforce Page:** `VulnerableAccountController.page`

```html
<!-- ❌ TRAP: action="{!...}" triggers DML immediately on initial GET load -->
<apex:page controller="VulnerableAccountController" action="{!deactivateAccountOnLoad}">
    <apex:pageBlock title="Account Status">
        <p>Account <strong>{!acc.Name}</strong> has been deactivated.</p>
    </apex:pageBlock>
</apex:page>
```

## The Secure Pattern

To prevent CSRF, keep initial page loads (GET) strictly read-only, and trigger DML only through an explicit user action inside `<apex:form>` (such as `<apex:commandButton>` or `<apex:commandLink>`). Salesforce automatically injects and validates a hidden cryptographic token (com.salesforce.visualforce.ViewStateCSRF) on every `<apex:form>` submission.


**Apex Controller:** `SafeAccountController.cls`
```java
public with sharing class SafeAccountController {
    public Account acc { get; set; }

    // ✅ SAFE: Constructor only reads data; performs zero DML on GET
    public SafeAccountController() {
        Id accId = ApexPages.currentPage().getParameters().get('id');
        if (accId != null) {
            acc = [SELECT Id, Name, Active__c FROM Account WHERE Id = :accId LIMIT 1];
        }
    }

    // ✅ SAFE: Runs only when the user clicks the button inside <apex:form> (POST)
    public PageReference confirmDeactivate() {
        if (acc != null) {
            try {
                acc.Active__c = 'No';
                update acc;
                ApexPages.addMessage(new ApexPages.Message(
                    ApexPages.Severity.CONFIRM, 'Account deactivated safely.'
                ));
            } catch (DmlException e) {
                ApexPages.addMessages(e);
            }
        }
        return null;
    }
}
```

**Visualforce Page:** `SafeAccountController.page`

```html
<!-- ✅ No DML in <apex:page action="..."> -->
<apex:page controller="SafeAccountController" lightningStylesheets="true">
    <apex:pageMessages />

    <!-- <apex:form> automatically generates and validates Salesforce's anti-CSRF token -->
    <apex:form id="deactivateForm">
        <apex:pageBlock title="Confirm Account Deactivation">
            <apex:pageBlockSection columns="1">
                <apex:outputField value="{!acc.Name}" />
                <apex:outputField value="{!acc.Active__c}" />
            </apex:pageBlockSection>

            <apex:pageBlockButtons location="bottom">
                <apex:commandButton value="Confirm Deactivate" action="{!confirmDeactivate}" />
            </apex:pageBlockButtons>
        </apex:pageBlock>
    </apex:form>
</apex:page>
```

---